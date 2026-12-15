from dataclasses import dataclass
from functools import cache
from typing import Annotated

import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.config import supabase_url

bearer = HTTPBearer(auto_error=False)


@dataclass(frozen=True)
class CurrentUser:
    id: str
    email: str | None
    token: str


@cache
def _jwks() -> jwt.PyJWKClient:
    # Fetches Supabase's public signing keys once and caches them.
    return jwt.PyJWKClient(f"{supabase_url()}/auth/v1/.well-known/jwks.json")


def _unauthorized() -> HTTPException:
    return HTTPException(401, "Invalid or missing token", headers={"WWW-Authenticate": "Bearer"})


def current_user(
    creds: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)],
) -> CurrentUser:
    """Verify the Supabase access token locally (signature, expiry, audience, issuer)."""
    if creds is None:
        raise _unauthorized()
    token = creds.credentials
    try:
        key = _jwks().get_signing_key_from_jwt(token).key
        claims = jwt.decode(
            token,
            key,
            algorithms=["ES256"],
            audience="authenticated",
            issuer=f"{supabase_url()}/auth/v1",
        )
    except jwt.PyJWTError:
        raise _unauthorized() from None
    return CurrentUser(id=claims["sub"], email=claims.get("email"), token=token)


CurrentUserDep = Annotated[CurrentUser, Depends(current_user)]
