import time
from types import SimpleNamespace

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi.testclient import TestClient

from app import auth
from app.auth import CurrentUser
from app.db import user_db
from app.main import app

URL = "https://example.supabase.co"
KEY = ec.generate_private_key(ec.SECP256R1())
client = TestClient(app)


@pytest.fixture(autouse=True)
def _env(monkeypatch):
    monkeypatch.setenv("SUPABASE_URL", URL)
    monkeypatch.setenv("SUPABASE_ANON_KEY", "anon-key")
    # Stand in for Supabase's JWKS endpoint: our test key is the signing key.
    jwks = SimpleNamespace(
        get_signing_key_from_jwt=lambda _t: SimpleNamespace(key=KEY.public_key())
    )
    monkeypatch.setattr(auth, "_jwks", lambda: jwks)


def token(**overrides) -> str:
    claims = {
        "sub": "user-1",
        "email": "a@example.com",
        "aud": "authenticated",
        "iss": f"{URL}/auth/v1",
        "exp": int(time.time()) + 600,
    } | overrides
    return jwt.encode(claims, KEY, algorithm="ES256", headers={"kid": "test"})


def get_me(tok: str | None):
    headers = {"Authorization": f"Bearer {tok}"} if tok else {}
    return client.get("/me", headers=headers)


class FakeDb:
    def __init__(self, rows):
        self.rows = rows

    def table(self, _name):
        return self

    def select(self, _cols):
        return self

    def eq(self, _col, _val):
        return self

    def execute(self):
        return SimpleNamespace(data=self.rows)


@pytest.fixture
def fake_db():
    app.dependency_overrides[user_db] = lambda: FakeDb([{"display_name": "Asha"}])
    yield
    app.dependency_overrides.clear()


def test_me_returns_user_and_profile(fake_db):
    r = get_me(token())
    assert r.status_code == 200
    assert r.json() == {"id": "user-1", "email": "a@example.com", "display_name": "Asha"}


def test_me_without_token_is_401():
    assert get_me(None).status_code == 401


@pytest.mark.parametrize(
    "bad",
    [
        "not-a-jwt",
        token(exp=int(time.time()) - 10),
        token(aud="anon"),
        token(iss="https://evil.example/auth/v1"),
    ],
)
def test_me_with_bad_token_is_401(bad):
    assert get_me(bad).status_code == 401


def test_token_signed_by_another_key_is_401():
    other = ec.generate_private_key(ec.SECP256R1())
    forged = jwt.encode(
        {"sub": "u", "aud": "authenticated", "iss": f"{URL}/auth/v1", "exp": int(time.time()) + 60},
        other,
        algorithm="ES256",
    )
    assert get_me(forged).status_code == 401


def test_user_db_acts_as_the_user():
    gen = user_db(CurrentUser(id="user-1", email=None, token="the-user-token"))
    db = next(gen)
    assert db.session.headers["Authorization"] == "Bearer the-user-token"
    assert db.session.headers["apikey"] == "anon-key"
    gen.close()
