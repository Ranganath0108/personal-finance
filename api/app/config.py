import os


def allowed_origins() -> list[str]:
    """Browser origins allowed to call the API (comma-separated)."""
    raw = os.environ.get("ALLOWED_ORIGINS", "http://localhost:3000")
    return [o.strip() for o in raw.split(",") if o.strip()]


def supabase_url() -> str:
    return os.environ["SUPABASE_URL"].rstrip("/")


def postgrest_url() -> str:
    """Where PostgREST lives. Supabase serves it under /rest/v1; the integration tests
    point SUPABASE_REST_URL straight at a PostgREST container instead."""
    return os.environ.get("SUPABASE_REST_URL") or f"{supabase_url()}/rest/v1"


def supabase_anon_key() -> str:
    """The public (publishable) key; user data is read with the user's own token."""
    return os.environ["SUPABASE_ANON_KEY"]
