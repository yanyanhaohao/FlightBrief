from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, Form, HTTPException, Request, status
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.templating import Jinja2Templates
from jose import JWTError, jwt
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.auth import hash_password
from app.config import settings
from app.database import get_db
from app.models import User, UserFavorite

router = APIRouter(tags=["admin"])
templates = Jinja2Templates(directory=str(__import__("pathlib").Path(__file__).resolve().parent / "templates"))

ADMIN_COOKIE = "admin_session"


def _create_admin_token() -> str:
    expire = datetime.now(timezone.utc) + timedelta(hours=settings.admin_session_hours)
    payload = {"role": "admin", "exp": expire}
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)


def _admin_logged_in(request: Request) -> bool:
    token = request.cookies.get(ADMIN_COOKIE)
    if not token:
        return False
    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
        return payload.get("role") == "admin"
    except JWTError:
        return False


def _login_redirect() -> RedirectResponse:
    return RedirectResponse("/admin/login", status_code=status.HTTP_303_SEE_OTHER)


@router.get("/admin", response_class=HTMLResponse)
def admin_root(request: Request):
    if _admin_logged_in(request):
        return RedirectResponse("/admin/dashboard", status_code=status.HTTP_303_SEE_OTHER)
    return _login_redirect()


@router.get("/admin/login", response_class=HTMLResponse)
def admin_login_page(request: Request):
    if _admin_logged_in(request):
        return RedirectResponse("/admin/dashboard", status_code=status.HTTP_303_SEE_OTHER)
    return templates.TemplateResponse(request, "admin_login.html", {"error": None})


@router.post("/admin/login")
def admin_login(
    request: Request,
    username: str = Form(...),
    password: str = Form(...),
):
    if username != settings.admin_username or password != settings.admin_password:
        return templates.TemplateResponse(
            request,
            "admin_login.html",
            {"error": "管理员账号或密码错误"},
            status_code=status.HTTP_401_UNAUTHORIZED,
        )
    response = RedirectResponse("/admin/dashboard", status_code=status.HTTP_303_SEE_OTHER)
    response.set_cookie(
        ADMIN_COOKIE,
        _create_admin_token(),
        httponly=True,
        samesite="lax",
        max_age=settings.admin_session_hours * 3600,
    )
    return response


@router.post("/admin/logout")
def admin_logout():
    response = RedirectResponse("/admin/login", status_code=status.HTTP_303_SEE_OTHER)
    response.delete_cookie(ADMIN_COOKIE)
    return response


@router.get("/admin/dashboard", response_class=HTMLResponse)
def admin_dashboard(request: Request, db: Session = Depends(get_db)):
    if not _admin_logged_in(request):
        return _login_redirect()
    fav_counts = dict(
        db.query(UserFavorite.user_id, func.count(UserFavorite.id))
        .group_by(UserFavorite.user_id)
        .all()
    )
    users = db.query(User).order_by(User.created_at.desc()).all()
    rows = [
        {
            "id": u.id,
            "username": u.username,
            "created_at": u.created_at.strftime("%Y-%m-%d %H:%M") if u.created_at else "",
            "favorites": fav_counts.get(u.id, 0),
        }
        for u in users
    ]
    return templates.TemplateResponse(
        request,
        "admin_dashboard.html",
        {"users": rows, "total": len(rows)},
    )


@router.get("/admin/users/{user_id}", response_class=HTMLResponse)
def admin_user_detail(user_id: int, request: Request, db: Session = Depends(get_db)):
    if not _admin_logged_in(request):
        return _login_redirect()
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="用户不存在")
    favorites = (
        db.query(UserFavorite)
        .filter(UserFavorite.user_id == user.id)
        .order_by(UserFavorite.created_at.asc())
        .all()
    )
    return templates.TemplateResponse(
        request,
        "admin_user_detail.html",
        {
            "user": user,
            "favorites": favorites,
            "created_at": user.created_at.strftime("%Y-%m-%d %H:%M") if user.created_at else "",
        },
    )


@router.post("/admin/users/{user_id}/delete")
def admin_delete_user(user_id: int, request: Request, db: Session = Depends(get_db)):
    if not _admin_logged_in(request):
        return _login_redirect()
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="用户不存在")
    db.delete(user)
    db.commit()
    return RedirectResponse("/admin/dashboard", status_code=status.HTTP_303_SEE_OTHER)


@router.post("/admin/users/{user_id}/reset-password")
def admin_reset_password(
    user_id: int,
    request: Request,
    new_password: str = Form(...),
    db: Session = Depends(get_db),
):
    if not _admin_logged_in(request):
        return _login_redirect()
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="用户不存在")
    pwd = new_password.strip()
    if len(pwd) < 6:
        raise HTTPException(status_code=400, detail="密码至少 6 位")
    user.password_hash = hash_password(pwd)
    db.commit()
    return RedirectResponse(f"/admin/users/{user_id}", status_code=status.HTTP_303_SEE_OTHER)
