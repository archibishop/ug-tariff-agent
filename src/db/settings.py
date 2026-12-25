import os


def database_url() -> str | None:
    url = os.environ.get("DATABASE_URL", "").strip()
    return url or None
