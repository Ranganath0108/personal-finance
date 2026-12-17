"""Write a throwaway ES256 key for one integration run: private.pem for signing test tokens
and jwks.json (public part only) for PostgREST. Usage: make_key.py <output dir>"""

import json
import sys
from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import ec
from jwt.algorithms import ECAlgorithm

out = Path(sys.argv[1])
key = ec.generate_private_key(ec.SECP256R1())
(out / "private.pem").write_bytes(
    key.private_bytes(
        serialization.Encoding.PEM,
        serialization.PrivateFormat.PKCS8,
        serialization.NoEncryption(),
    )
)
jwk = json.loads(ECAlgorithm.to_jwk(key.public_key()))
jwk.update({"kid": "test", "alg": "ES256", "use": "sig"})
(out / "jwks.json").write_text(json.dumps({"keys": [jwk]}))
