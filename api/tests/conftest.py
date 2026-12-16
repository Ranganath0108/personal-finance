from types import SimpleNamespace

import pytest
from fastapi.testclient import TestClient

from app import auth
from app.db import user_db
from app.main import app
from tests.helpers import KEY, URL, FakeDb, token


@pytest.fixture(autouse=True)
def _env(monkeypatch):
    monkeypatch.setenv("SUPABASE_URL", URL)
    monkeypatch.setenv("SUPABASE_ANON_KEY", "anon-key")
    # Stand in for Supabase's JWKS endpoint: our test key is the signing key.
    jwks = SimpleNamespace(
        get_signing_key_from_jwt=lambda _t: SimpleNamespace(key=KEY.public_key())
    )
    monkeypatch.setattr(auth, "_jwks", lambda: jwks)


@pytest.fixture
def client():
    yield TestClient(app)
    app.dependency_overrides.clear()


@pytest.fixture
def use_db(client):
    """Make the API use a FakeDb; the user is still signed in via a real test token."""

    def _use(rows=None, error=None) -> FakeDb:
        db = FakeDb(rows, error)
        app.dependency_overrides[user_db] = lambda: db
        return db

    return _use


@pytest.fixture
def auth_headers():
    return {"Authorization": f"Bearer {token()}"}
