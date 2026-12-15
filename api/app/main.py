from fastapi import FastAPI
from pydantic import BaseModel

from app.auth import CurrentUserDep
from app.db import UserDb

app = FastAPI(title="Personal Finance API")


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
