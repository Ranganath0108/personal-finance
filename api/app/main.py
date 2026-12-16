from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from app.auth import CurrentUserDep
from app.config import allowed_origins
from app.db import UserDb
from app.routes import accounts

app = FastAPI(title="Personal Finance API")
app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins(),
    allow_methods=["*"],
    allow_headers=["Authorization", "Content-Type"],
)

app.include_router(accounts.router)


class Me(BaseModel):
    id: str
    email: str | None
    display_name: str | None


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/me", response_model=Me, responses={401: {"description": "Invalid or missing token"}})
def me(user: CurrentUserDep, db: UserDb) -> Me:
    """The signed-in user. display_name is read through RLS with the user's own token."""
    rows = db.table("profiles").select("display_name").eq("user_id", user.id).execute().data
    return Me(
        id=user.id,
        email=user.email,
        display_name=rows[0]["display_name"] if rows else None,
    )
