import os
from datetime import datetime
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, Query
from sqlmodel import Session, select, text

from ..models import Article, get_session, sync_fts_article
from ..auth import get_current_user

router = APIRouter(tags=["articles"])

UPLOAD_DIR = "/app/app/static/uploads"


@router.post("/", response_model=Article, status_code=201)
async def create_article(
    title: str = Form(...),
    content: str = Form(...),
    image: Optional[UploadFile] = File(None),
    session: Session = Depends(get_session),
    user=Depends(get_current_user),
):
    img_path = None
    if image and image.filename:
        os.makedirs(UPLOAD_DIR, exist_ok=True)
        dest = os.path.join(UPLOAD_DIR, image.filename)
        with open(dest, "wb") as f:
            content_bytes = await image.read()
            f.write(content_bytes)
        img_path = f"/static/uploads/{image.filename}"

    article = Article(title=title, content=content, image_path=img_path)
    session.add(article)
    session.commit()
    session.refresh(article)
    sync_fts_article(session, article, "insert")
    return article


@router.get("/", response_model=List[Article])
def list_articles(
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    session: Session = Depends(get_session),
):
    articles = session.exec(
        select(Article).offset(skip).limit(limit)
    ).all()
    return articles


@router.get("/search", response_model=List[Article])
def search_articles(
    q: str = Query(..., min_length=1, description="Kata kunci pencarian"),
    session: Session = Depends(get_session),
):
    try:
        rows = session.exec(
            text("SELECT rowid FROM article_fts WHERE article_fts MATCH :q"),
            {"q": q},
        ).all()
        ids = []
        for r in rows:
            ids.append(int(r[0]) if isinstance(r, tuple) else int(r))
        if not ids:
            return []
        articles = session.exec(select(Article).where(Article.id.in_(ids))).all()
        return articles
    except Exception:
        # Fallback to LIKE search
        articles = session.exec(
            select(Article).where(
                Article.title.contains(q) | Article.content.contains(q)
            )
        ).all()
        return articles


@router.get("/{article_id}", response_model=Article)
def get_article(article_id: int, session: Session = Depends(get_session)):
    article = session.get(Article, article_id)
    if not article:
        raise HTTPException(status_code=404, detail="Artikel tidak ditemukan")
    return article


@router.put("/{article_id}", response_model=Article)
async def update_article(
    article_id: int,
    title: str = Form(...),
    content: str = Form(...),
    image: Optional[UploadFile] = File(None),
    session: Session = Depends(get_session),
    user=Depends(get_current_user),
):
    article = session.get(Article, article_id)
    if not article:
        raise HTTPException(status_code=404, detail="Artikel tidak ditemukan")

    article.title = title
    article.content = content

    if image and image.filename:
        os.makedirs(UPLOAD_DIR, exist_ok=True)
        dest = os.path.join(UPLOAD_DIR, image.filename)
        with open(dest, "wb") as f:
            content_bytes = await image.read()
            f.write(content_bytes)
        article.image_path = f"/static/uploads/{image.filename}"

    article.created_at = datetime.utcnow()
    session.add(article)
    session.commit()
    session.refresh(article)
    sync_fts_article(session, article, "update")
    return article


@router.delete("/{article_id}", status_code=204)
def delete_article(
    article_id: int,
    session: Session = Depends(get_session),
    user=Depends(get_current_user),
):
    article = session.get(Article, article_id)
    if not article:
        raise HTTPException(status_code=404, detail="Artikel tidak ditemukan")
    sync_fts_article(session, article, "delete")
    session.delete(article)
    session.commit()
    return None
