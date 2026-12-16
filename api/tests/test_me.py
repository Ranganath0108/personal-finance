import time

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec

from app.auth import CurrentUser
from app.db import user_db
from tests.helpers import URL, token


def get_me(client, tok):
    headers = {"Authorization": f"Bearer {tok}"} if tok else {}
    return client.get("/me", headers=headers)


def test_me_returns_user_and_profile(client, use_db):
    use_db([{"display_name": "Asha"}])
    r = get_me(client, token())
    assert r.status_code == 200
    assert r.json() == {"id": "user-1", "email": "a@example.com", "display_name": "Asha"}


def test_me_without_token_is_401(client):
    assert get_me(client, None).status_code == 401


@pytest.mark.parametrize(
    "bad",
    [
        "not-a-jwt",
        token(exp=int(time.time()) - 10),
        token(aud="anon"),
        token(iss="https://evil.example/auth/v1"),
    ],
)
def test_me_with_bad_token_is_401(client, bad):
    assert get_me(client, bad).status_code == 401


def test_token_signed_by_another_key_is_401(client):
    other = ec.generate_private_key(ec.SECP256R1())
    forged = jwt.encode(
        {"sub": "u", "aud": "authenticated", "iss": f"{URL}/auth/v1", "exp": int(time.time()) + 60},
        other,
        algorithm="ES256",
    )
    assert get_me(client, forged).status_code == 401


def test_user_db_acts_as_the_user():
    gen = user_db(CurrentUser(id="user-1", email=None, token="the-user-token"))
    db = next(gen)
    assert db.session.headers["Authorization"] == "Bearer the-user-token"
    assert db.session.headers["apikey"] == "anon-key"
    gen.close()
