import time
from types import SimpleNamespace

import jwt
from cryptography.hazmat.primitives.asymmetric import ec

URL = "https://example.supabase.co"
KEY = ec.generate_private_key(ec.SECP256R1())


def token(**overrides) -> str:
    claims = {
        "sub": "user-1",
        "email": "a@example.com",
        "aud": "authenticated",
        "iss": f"{URL}/auth/v1",
        "exp": int(time.time()) + 600,
    } | overrides
    return jwt.encode(claims, KEY, algorithm="ES256", headers={"kid": "test"})


class FakeDb:
    """Records the query chain and returns canned rows (or raises) on execute()."""

    def __init__(self, rows=None, error=None):
        self.rows, self.error, self.calls = rows or [], error, []

    def __getattr__(self, name):
        def record(*args):
            self.calls.append((name, args))
            return self

        return record

    def execute(self):
        if self.error:
            raise self.error
        return SimpleNamespace(data=self.rows)
