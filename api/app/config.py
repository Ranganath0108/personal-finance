import os


def allowed_origins() -> list[str]:
    """Browser origins allowed to call the API (comma-separated)."""
    raw = os.environ.get("ALLOWED_ORIGINS", "http://localhost:3000")
    return [o.strip() for o in raw.split(",") if o.strip()]


def supabase_url() -> str:
    return os.environ["SUPABASE_URL"].rstrip("/")


def supabase_anon_key() -> str:
    """The public (publishable) key; user data is read with the user's own token."""
    return os.environ["SUPABASE_ANON_KEY"]
