from datetime import UTC, datetime
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, HTTPException
from postgrest.exceptions import APIError
from pydantic import BaseModel, Field, StringConstraints

from app.auth import CurrentUserDep
from app.db import UserDb

router = APIRouter(prefix="/accounts", tags=["accounts"])

AccountType = Literal["bank", "cash", "credit_card", "wallet"]
AccountName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]
# numeric(14,2): PostgREST sends it as a JSON number, which a double holds exactly at 14 digits.
Money = Annotated[Decimal, Field(max_digits=14, decimal_places=2)]


class Account(BaseModel):
    id: UUID
    name: str
    type: AccountType
    opening_balance: Money
    # Computed in Postgres (the account_balances view): opening balance plus transactions.
    balance: Money
    archived_at: datetime | None
    created_at: datetime


class AccountCreate(BaseModel):
    name: AccountName
    type: AccountType
    opening_balance: Money = Decimal(0)


class AccountUpdate(BaseModel):
    """Only the fields sent are changed. `archived` true archives, false restores."""

    name: AccountName | None = None
    type: AccountType | None = None
    opening_balance: Money | None = None
    archived: bool | None = None


_DUPLICATE_NAME = HTTPException(409, "You already have an active account with this name")
_ERRORS = {401: {"description": "Invalid or missing token"}}
_CONFLICT = {409: {"description": "Active account name already used"}}


def _unique_violation(err: APIError) -> bool:
    return err.json().get("code") == "23505"


def _with_balance(db: UserDb, account_id: str) -> dict:
    """Re-read one account from the view so write responses carry the balance too."""
    return db.table("account_balances").select("*").eq("id", account_id).execute().data[0]


@router.get("", response_model=list[Account], responses=_ERRORS)
def list_accounts(_user: CurrentUserDep, db: UserDb, include_archived: bool = False):
    """The user's accounts, oldest first. Archived ones are hidden unless asked for."""
    query = db.table("account_balances").select("*").order("created_at")
    if not include_archived:
        query = query.is_("archived_at", "null")
    return query.execute().data


@router.post(
    "",
    status_code=201,
    response_model=Account,
    responses=_ERRORS | _CONFLICT,
)
def create_account(body: AccountCreate, _user: CurrentUserDep, db: UserDb):
    # user_id is filled in by the database from the token (default auth.uid()).
    try:
        rows = db.table("accounts").insert(body.model_dump(mode="json")).execute().data
    except APIError as err:
        if _unique_violation(err):
            raise _DUPLICATE_NAME from None
        raise
    return _with_balance(db, rows[0]["id"])


@router.patch(
    "/{account_id}",
    response_model=Account,
    responses=_ERRORS
    | {
        404: {"description": "No such account"},
        409: {"description": "Active account name already used"},
    },
)
def update_account(account_id: UUID, body: AccountUpdate, _user: CurrentUserDep, db: UserDb):
    changes = body.model_dump(mode="json", exclude_unset=True, exclude={"archived"})
    if body.archived is not None:
        changes["archived_at"] = datetime.now(UTC).isoformat() if body.archived else None
    if not changes:
        raise HTTPException(422, "Nothing to update")
    try:
        rows = db.table("accounts").update(changes).eq("id", str(account_id)).execute().data
    except APIError as err:
        if _unique_violation(err):
            raise _DUPLICATE_NAME from None
        raise
    # RLS hides other users' rows, so "not yours" and "does not exist" look the same.
    if not rows:
        raise HTTPException(404, "No such account")
    return _with_balance(db, rows[0]["id"])
