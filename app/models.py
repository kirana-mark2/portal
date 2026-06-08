from datetime import datetime
from sqlmodel import SQLModel, Field, create_engine, Session
from typing import Optional

DB_PATH = "sqlite:///./app/db/portal.db"

engine = create_engine(DB_PATH, echo=False, connect_args={"check_same_thread": False})


class User(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    username: str = Field(index=True, unique=True)
    hashed_password: str
    role: str = Field(default="editor")


class Article(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    title: str
    content: str
    image_path: Optional[str] = None
    created_at: datetime = Field(default_factory=datetime.utcnow)


def get_session():
    with Session(engine) as session:
        yield session


def init_db():
    import sqlite3, os
    SQLModel.metadata.create_all(engine)

    db_dir = os.path.dirname(engine.url.database)
    os.makedirs(db_dir, exist_ok=True)
    raw = sqlite3.connect(engine.url.database)
    raw.executescript(
        """
        CREATE VIRTUAL TABLE IF NOT EXISTS article_fts
            USING fts5(title, content, content='article', content_rowid='id');
        """
    )
    raw.close()


def sync_fts_article(session: Session, article: Article, operation: str = "insert"):
    """Manually sync article to FTS index."""
    import sqlite3
    try:
        raw = sqlite3.connect(engine.url.database)
        if operation == "insert":
            raw.execute(
                "INSERT INTO article_fts(rowid, title, content) VALUES (?, ?, ?)",
                (article.id, article.title, article.content)
            )
        elif operation == "update":
            raw.execute("DELETE FROM article_fts WHERE rowid = ?", (article.id,))
            raw.execute(
                "INSERT INTO article_fts(rowid, title, content) VALUES (?, ?, ?)",
                (article.id, article.title, article.content)
            )
        elif operation == "delete":
            raw.execute("DELETE FROM article_fts WHERE rowid = ?", (article.id,))
        raw.commit()
        raw.close()
    except Exception:
        pass  # FTS sync failure should not break CRUD
