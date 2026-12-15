import os


def supabase_url() -> str:
    return os.environ["SUPABASE_URL"].rstrip("/")


def supabase_anon_key() -> str:
    """The public (publishable) key; user data is read with the user's own token."""
    return os.environ["SUPABASE_ANON_KEY"]
