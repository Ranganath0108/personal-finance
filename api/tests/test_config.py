from app.config import postgrest_url


def test_postgrest_url_defaults_to_supabases_rest_path():
    assert postgrest_url() == "https://example.supabase.co/rest/v1"


def test_postgrest_url_can_be_overridden(monkeypatch):
    monkeypatch.setenv("SUPABASE_REST_URL", "http://localhost:54331")
    assert postgrest_url() == "http://localhost:54331"
