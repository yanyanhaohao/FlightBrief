from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy.orm import Session

from app.admin_routes import router as admin_router
from app.auth import create_access_token, get_current_user, hash_password, verify_password
from app.config import settings
from app.database import Base, engine, get_db
from app.email_notify import send_new_user_notification
from app.models import User, UserFavorite
from app.schemas import (
    FavoriteRequest,
    FavoriteResponse,
    LoginRequest,
    RegisterRequest,
    TokenResponse,
    UserResponse,
)

Base.metadata.create_all(bind=engine)

app = FastAPI(title="TAF-METAR Auth API", version="0.1.0")

origins = [o.strip() for o in settings.cors_origins.split(",") if o.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins if origins != ["*"] else ["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(admin_router)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/auth/register", response_model=TokenResponse)
def register(body: RegisterRequest, db: Session = Depends(get_db)):
    username = body.username.strip()
    if db.query(User).filter(User.username == username).first():
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="用户名已存在")
    user = User(username=username, password_hash=hash_password(body.password))
    db.add(user)
    db.commit()
    db.refresh(user)
    total = db.query(User).count()
    send_new_user_notification(user.username, total)
    token = create_access_token(user.username)
    return TokenResponse(access_token=token, username=user.username)


@app.post("/auth/login", response_model=TokenResponse)
def login(body: LoginRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.username == body.username.strip()).first()
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="用户名或密码错误")
    token = create_access_token(user.username)
    return TokenResponse(access_token=token, username=user.username)


@app.get("/auth/me", response_model=UserResponse)
def me(user: User = Depends(get_current_user)):
    return UserResponse(username=user.username)


@app.get("/user/favorites", response_model=list[FavoriteResponse])
def list_favorites(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    rows = (
        db.query(UserFavorite)
        .filter(UserFavorite.user_id == user.id)
        .order_by(UserFavorite.created_at.asc())
        .all()
    )
    return [FavoriteResponse(icao=r.icao, label=r.label or "") for r in rows]


@app.post("/user/favorites", response_model=FavoriteResponse, status_code=status.HTTP_201_CREATED)
def add_favorite(body: FavoriteRequest, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    icao = body.icao.strip().upper()
    existing = (
        db.query(UserFavorite)
        .filter(UserFavorite.user_id == user.id, UserFavorite.icao == icao)
        .first()
    )
    if existing:
        if body.label.strip():
            existing.label = body.label.strip()
            db.commit()
            db.refresh(existing)
        return FavoriteResponse(icao=existing.icao, label=existing.label or "")
    row = UserFavorite(user_id=user.id, icao=icao, label=body.label.strip())
    db.add(row)
    db.commit()
    db.refresh(row)
    return FavoriteResponse(icao=row.icao, label=row.label or "")


@app.delete("/user/favorites/{icao}", status_code=status.HTTP_204_NO_CONTENT)
def remove_favorite(icao: str, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    code = icao.strip().upper()
    row = (
        db.query(UserFavorite)
        .filter(UserFavorite.user_id == user.id, UserFavorite.icao == code)
        .first()
    )
    if not row:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="未关注该机场")
    db.delete(row)
    db.commit()
    return None
