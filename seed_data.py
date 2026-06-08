from sqlmodel import Session, select
from app.models import engine, User, Article, get_password_hash

def create_dummy():
    with Session(engine) as session:
        if not session.exec(select(User).where(User.username == "mad ded")).first():
            session.add(User(username="mad ded", hashed_password=get_password_hash("password123"), role="admin"))
        if not session.exec(select(User).where(User.username == "kirana")).first():
            session.add(User(username="kirana", hashed_password=get_password_hash("password123"), role="editor"))
        articles = [
            {"title": "Selamat Datang di Portal", "content": "Ini adalah artikel contoh pertama."},
            {"title": "Panduan Dashboard", "content": "Langkah‑langkah melihat statistik CPU, Mem, Disk."},
            {"title": "Tips Produktivitas", "content": "Gunakan mode gelap untuk mengurangi silau."},
        ]
        for a in articles:
            if not session.exec(select(Article).where(Article.title == a["title"])):
                session.add(Article(**a))
        session.commit()
        print("✅ Dummy data dibuat")

if __name__ == "__main__":
    create_dummy()
