from collections.abc import Iterator
from typing import Annotated

from fastapi import Depends
from postgrest import SyncPostgrestClient

from app.auth import CurrentUserDep
from app.config import supabase_anon_key, supabase_url


def user_db(user: CurrentUserDep) -> Iterator[SyncPostgrestClient]:
    """A PostgREST client that acts as the signed-in user, so RLS applies."""
    client = SyncPostgrestClient(
        f"{supabase_url()}/rest/v1",
        headers={"apikey": supabase_anon_key(), "Authorization": f"Bearer {user.token}"},
    )
    try:
        yield client
    finally:
        client.aclose()


UserDb = Annotated[SyncPostgrestClient, Depends(user_db)]
