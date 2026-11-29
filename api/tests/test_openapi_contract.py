from scripts.export_openapi import SPEC_PATH, render


def test_committed_openapi_matches_code():
    assert SPEC_PATH.read_text() == render(), (
        "api/openapi.json is out of date. Run: uv run python -m scripts.export_openapi"
    )
