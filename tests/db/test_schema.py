import os

import psycopg
import pytest

from db.migrate import apply_migrations

EXPECTED_COLUMNS = {
    "source_document": {
        "id",
        "title",
        "url",
        "edition",
        "published_on",
        "sha256",
        "fetched_at",
    },
    "tariff_line": {
        "code",
        "heading",
        "parent_code",
        "description",
        "unit",
        "base_rate_type",
        "base_rate",
        "specific_amount",
        "specific_unit",
        "edition",
        "source_id",
        "page",
    },
    "legal_note": {"id", "scope", "scope_id", "text", "edition", "source_id", "page"},
    "rate_measure": {
        "id",
        "code",
        "country",
        "product_wording",
        "rate_type",
        "rate",
        "specific_amount",
        "specific_unit",
        "valid_from",
        "valid_to",
        "source_id",
        "page",
        "reviewed_by",
    },
    "ruling": {
        "reference",
        "issued_on",
        "description",
        "code",
        "country",
        "dataset_split",
        "source_id",
    },
    "chunk": {
        "id",
        "kind",
        "source_id",
        "edition",
        "doc_title",
        "section",
        "subsection",
        "chapter",
        "heading",
        "code",
        "chunk_index",
        "parent_chunk_id",
        "page",
        "text",
        "search_text",
        "content_hash",
        "chunker_version",
    },
    "chunk_embedding": {
        "chunk_id",
        "embedding_model",
        "dimensions",
        "embedding",
        "created_at",
    },
    "prompt_version": {
        "name",
        "version",
        "sha256",
        "model",
        "schema_name",
        "created_at",
    },
    "case_session": {
        "id",
        "description",
        "facts",
        "questions_asked",
        "status",
        "outcome",
        "created_at",
    },
    "trace_step": {
        "id",
        "case_id",
        "step",
        "tool",
        "input",
        "output",
        "model",
        "prompt_version",
        "tokens",
        "cost",
        "duration_ms",
        "attempt",
        "error",
    },
    "eval_run": {
        "id",
        "git_commit",
        "config",
        "dataset_version",
        "metrics",
        "created_at",
    },
}


@pytest.fixture(scope="module")
def database_url() -> str:
    url = os.environ.get("DATABASE_URL")
    if not url:
        pytest.skip("DATABASE_URL is not set")
    apply_migrations(url)
    return url


def test_migrations_create_the_planned_tables(database_url: str) -> None:
    with psycopg.connect(database_url) as conn:
        tables = {
            row[0]
            for row in conn.execute(
                """
                SELECT tablename
                FROM pg_tables
                WHERE schemaname = 'public'
                """
            )
        }
        assert set(EXPECTED_COLUMNS) <= tables

        for table, columns in EXPECTED_COLUMNS.items():
            found = {
                row[0]
                for row in conn.execute(
                    """
                    SELECT column_name
                    FROM information_schema.columns
                    WHERE table_schema = 'public' AND table_name = %s
                    """,
                    (table,),
                )
            }
            assert columns <= found, table


def test_tariff_codes_keep_leading_zeros(database_url: str) -> None:
    with psycopg.connect(database_url) as conn:
        source_id = conn.execute(
            """
            INSERT INTO source_document (title, edition, sha256)
            VALUES ('schema test', 'test', 'leading-zero-check')
            ON CONFLICT (sha256) DO UPDATE SET title = EXCLUDED.title
            RETURNING id
            """
        ).fetchone()[0]
        conn.execute(
            """
            INSERT INTO tariff_line (
                code, heading, description, base_rate_type, edition, source_id
            )
            VALUES ('0101.21.00', '0101', 'Pure-bred breeding horses', 'ad_valorem', 'test', %s)
            ON CONFLICT (code, edition) DO NOTHING
            """,
            (source_id,),
        )
        stored = conn.execute(
            "SELECT code FROM tariff_line WHERE code = '0101.21.00' AND edition = 'test'"
        ).fetchone()
        conn.commit()

    assert stored == ("0101.21.00",)


def test_second_migration_run_applies_nothing(database_url: str) -> None:
    assert apply_migrations(database_url) == []
