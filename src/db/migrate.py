from pathlib import Path

import psycopg

from db.settings import database_url

MIGRATIONS_DIR = Path(__file__).resolve().parents[2] / "migrations"


def apply_migrations(url: str | None = None) -> list[str]:
    target = url or database_url()
    if not target:
        raise RuntimeError("DATABASE_URL is not set")

    applied: list[str] = []
    with psycopg.connect(target) as conn:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS schema_migration (
                version TEXT PRIMARY KEY,
                applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            )
            """
        )
        done = {
            row[0]
            for row in conn.execute("SELECT version FROM schema_migration").fetchall()
        }
        for path in sorted(MIGRATIONS_DIR.glob("*.sql")):
            version = path.name
            if version in done:
                continue
            conn.execute(path.read_text())
            conn.execute(
                "INSERT INTO schema_migration (version) VALUES (%s)",
                (version,),
            )
            applied.append(version)
        conn.commit()
    return applied


def main() -> None:
    applied = apply_migrations()
    if applied:
        print("Applied: " + ", ".join(applied))
    else:
        print("No pending migrations")


if __name__ == "__main__":
    main()
