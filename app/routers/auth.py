from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlmodel import Session, select
from ..models import User, get_session
from ..auth import create_access_token, authenticate_user, get_password_hash

router = APIRouter(tags=["auth"])


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


class LoginForm(BaseModel):
    username: str
    password: str


class UserCreate(BaseModel):
    username: str
    password: str
    role: str = "editor"


class UserResponse(BaseModel):
    id: int
    username: str
    role: str


@router.post("/login", response_model=TokenResponse)
def login(form: LoginForm, session: Session = Depends(get_session)):
    user = authenticate_user(session, form.username, form.password)
    if not user:
        raise HTTPException(status_code=400, detail="Username atau password salah")
    token = create_access_token(data={"sub": user.username})
    return {"access_token": token}


@router.post("/register", response_model=UserResponse)
def register(form: UserCreate, session: Session = Depends(get_session)):
    existing = session.exec(select(User).where(User.username == form.username)).first()
    if existing:
        raise HTTPException(status_code=400, detail="Username sudah terdaftar")
    user = User(
        username=form.username,
        hashed_password=get_password_hash(form.password),
        role=form.role,
    )
    session.add(user)
    session.commit()
    session.refresh(user)
    return user
