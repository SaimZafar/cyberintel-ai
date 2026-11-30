from datetime import datetime, timedelta, timezone

import bcrypt
import jwt
from fastapi import Depends, Header, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from .config import JWT_HOURS, JWT_SECRET, WORKER_KEY
from .db import SessionLocal, User

bearer = HTTPBearer(auto_error=False)


def hash_password(p: str) -> str:
    return bcrypt.hashpw(p.encode(), bcrypt.gensalt()).decode()


def verify_password(p: str, h: str) -> bool:
    try:
        return bcrypt.checkpw(p.encode(), h.encode())
    except ValueError:
        return False


def make_token(user: User) -> str:
    exp = datetime.now(timezone.utc) + timedelta(hours=JWT_HOURS)
    return jwt.encode({"sub": str(user.id), "role": user.role, "exp": exp}, JWT_SECRET, "HS256")


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def user_from_token(token: str, db) -> User:
    try:
        data = jwt.decode(token, JWT_SECRET, algorithms=["HS256"])
    except jwt.PyJWTError:
        raise HTTPException(401, "Invalid or expired token")
    user = db.get(User, int(data["sub"]))
    if not user:
        raise HTTPException(401, "User no longer exists")
    return user


def current_user(cred: HTTPAuthorizationCredentials = Depends(bearer), db=Depends(get_db)) -> User:
    if cred is None:
        raise HTTPException(401, "Not signed in")
    return user_from_token(cred.credentials, db)


def admin_only(user: User = Depends(current_user)) -> User:
    if user.role != "admin":
        raise HTTPException(403, "Admin only")
    return user


def worker_or_admin(x_worker_key: str | None = Header(default=None),
                    cred: HTTPAuthorizationCredentials = Depends(bearer), db=Depends(get_db)):
    """/ingest accepts the simulator's shared key, or an admin's token."""
    if x_worker_key and x_worker_key == WORKER_KEY:
        return None
    if cred is not None:
        user = user_from_token(cred.credentials, db)
        if user.role == "admin":
            return user
    raise HTTPException(401, "Worker key or admin token required")