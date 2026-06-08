from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select
from ..models import User, get_session
from ..auth import get_current_user, get_password_hash
from pydantic import BaseModel
from typing import List

router = APIRouter(tags=["users"])


class UserResponse(BaseModel):
    id: int
    username: str
    role: str


class UserUpdate(BaseModel):
    username: str = None
    password: str = None
    role: str = None


@router.get("/me", response_model=UserResponse)
def read_me(user: User = Depends(get_current_user)):
    return user


@router.get("/", response_model=List[UserResponse])
def list_users(
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    if user.role != "admin":
        raise HTTPException(status_code=403, detail="Hanya admin yang bisa melihat daftar user")
    users = session.exec(select(User)).all()
    return users


@router.put("/{user_id}", response_model=UserResponse)
def update_user(
    user_id: int,
    form: UserUpdate,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    if user.role != "admin" and user.id != user_id:
        raise HTTPException(status_code=403, detail="Tidak diizinkan")
    target = session.get(User, user_id)
    if not target:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")
    if form.username:
        target.username = form.username
    if form.password:
        target.hashed_password = get_password_hash(form.password)
    if form.role and user.role == "admin":
        target.role = form.role
    session.add(target)
    session.commit()
    session.refresh(target)
    return target


@router.delete("/{user_id}", status_code=204)
def delete_user(
    user_id: int,
    session: Session = Depends(get_session),
    user: User = Depends(get_current_user),
):
    if user.role != "admin":
        raise HTTPException(status_code=403, detail="Hanya admin yang bisa hapus user")
    target = session.get(User, user_id)
    if not target:
        raise HTTPException(status_code=404, detail="User tidak ditemukan")
    session.delete(target)
    session.commit()
    return None
