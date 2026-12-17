"""Fixtures for the integration tests. They run only through docker/api-it/run.sh, which
starts Postgres and PostgREST, seeds the two users below and sets the environment."""

import os
import time
from pathlib import Path
from types import SimpleNamespace

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives import serialization

from app import auth

ALICE = "aaaaaaaa-0000-0000-0000-000000000000"
BOB = "bbbbbbbb-0000-0000-0000-000000000000"


@pytest.fixture(scope="session")
def private_key():
    return serialization.load_pem_private_key(
        Path(os.environ["IT_PRIVATE_KEY_FILE"]).read_bytes(), password=None
    )


@pytest.fixture(autouse=True)
def _real_key(monkeypatch, private_key):
    # Same stub as the unit tests, but with the run's key, which PostgREST also trusts.
    jwks = SimpleNamespace(
        get_signing_key_from_jwt=lambda _t: SimpleNamespace(key=private_key.public_key())
    )
    monkeypatch.setattr(auth, "_jwks", lambda: jwks)


def _headers(private_key, user_id: str) -> dict[str, str]:
    token = jwt.encode(
        {
            "sub": user_id,
            "role": "authenticated",  # PostgREST switches to this database role
            "aud": "authenticated",
            "iss": f"{os.environ['SUPABASE_URL']}/auth/v1",
            "exp": int(time.time()) + 600,
        },
        private_key,
        algorithm="ES256",
        headers={"kid": "test"},
    )
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def alice(private_key):
    return _headers(private_key, ALICE)


@pytest.fixture
def bob(private_key):
    return _headers(private_key, BOB)


@pytest.fixture
def rest():
    """Call PostgREST directly as a user, for data the API cannot create yet (transactions)."""

    def call(method: str, path: str, headers: dict[str, str], json=None):
        r = httpx.request(
            method,
            f"{os.environ['SUPABASE_REST_URL']}{path}",
            headers=headers | {"Prefer": "return=representation"},
            json=json,
        )
        r.raise_for_status()
        return r.json()

    return call
