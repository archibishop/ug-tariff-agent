CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE source_document (
    id BIGSERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    url TEXT,
    edition TEXT NOT NULL,
    published_on DATE,
    sha256 TEXT NOT NULL UNIQUE,
    fetched_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE tariff_line (
    code TEXT NOT NULL,
    heading TEXT NOT NULL,
    parent_code TEXT,
    description TEXT NOT NULL,
    unit TEXT,
    base_rate_type TEXT NOT NULL,
    base_rate NUMERIC,
    specific_amount NUMERIC,
    specific_unit TEXT,
    edition TEXT NOT NULL,
    source_id BIGINT NOT NULL REFERENCES source_document (id),
    page INTEGER,
    PRIMARY KEY (code, edition)
);

CREATE TABLE legal_note (
    id BIGSERIAL PRIMARY KEY,
    scope TEXT NOT NULL CHECK (scope IN ('rule', 'section', 'chapter', 'subheading')),
    scope_id TEXT NOT NULL,
    text TEXT NOT NULL,
    edition TEXT NOT NULL,
    source_id BIGINT NOT NULL REFERENCES source_document (id),
    page INTEGER
);

CREATE TABLE rate_measure (
    id BIGSERIAL PRIMARY KEY,
    code TEXT NOT NULL,
    country TEXT NOT NULL,
    product_wording TEXT,
    rate_type TEXT NOT NULL,
    rate NUMERIC,
    specific_amount NUMERIC,
    specific_unit TEXT,
    valid_from DATE,
    valid_to DATE,
    source_id BIGINT NOT NULL REFERENCES source_document (id),
    page INTEGER,
    reviewed_by TEXT
);

CREATE TABLE ruling (
    reference TEXT PRIMARY KEY,
    issued_on DATE,
    description TEXT NOT NULL,
    code TEXT NOT NULL,
    country TEXT NOT NULL,
    dataset_split TEXT NOT NULL CHECK (dataset_split IN ('development', 'test')),
    source_id BIGINT REFERENCES source_document (id)
);

CREATE TABLE chunk (
    id BIGSERIAL PRIMARY KEY,
    kind TEXT NOT NULL CHECK (kind IN ('heading', 'line', 'note', 'ruling')),
    source_id BIGINT REFERENCES source_document (id),
    edition TEXT,
    doc_title TEXT,
    section TEXT,
    subsection TEXT,
    chapter TEXT,
    heading TEXT,
    code TEXT,
    chunk_index INTEGER NOT NULL,
    parent_chunk_id BIGINT REFERENCES chunk (id),
    page INTEGER,
    text TEXT NOT NULL,
    search_text TEXT NOT NULL,
    content_hash TEXT NOT NULL,
    chunker_version TEXT NOT NULL
);

CREATE TABLE chunk_embedding (
    chunk_id BIGINT NOT NULL REFERENCES chunk (id),
    embedding_model TEXT NOT NULL,
    dimensions INTEGER NOT NULL,
    embedding VECTOR NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (chunk_id, embedding_model)
);

CREATE TABLE prompt_version (
    name TEXT NOT NULL,
    version TEXT NOT NULL,
    sha256 TEXT NOT NULL,
    model TEXT NOT NULL,
    schema_name TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (name, version)
);

CREATE TABLE case_session (
    id UUID PRIMARY KEY,
    description TEXT NOT NULL,
    facts JSONB NOT NULL DEFAULT '{}'::JSONB,
    questions_asked JSONB NOT NULL DEFAULT '[]'::JSONB,
    status TEXT NOT NULL,
    outcome TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE trace_step (
    id BIGSERIAL PRIMARY KEY,
    case_id UUID NOT NULL REFERENCES case_session (id),
    step TEXT NOT NULL,
    tool TEXT,
    input JSONB,
    output JSONB,
    model TEXT,
    prompt_version TEXT,
    tokens INTEGER,
    cost NUMERIC,
    duration_ms INTEGER,
    attempt INTEGER NOT NULL DEFAULT 1,
    error TEXT
);

CREATE TABLE eval_run (
    id BIGSERIAL PRIMARY KEY,
    git_commit TEXT NOT NULL,
    config JSONB NOT NULL,
    dataset_version TEXT NOT NULL,
    metrics JSONB NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX tariff_line_heading_idx ON tariff_line (heading, edition);
CREATE INDEX legal_note_scope_idx ON legal_note (scope, scope_id, edition);
CREATE INDEX rate_measure_code_idx ON rate_measure (code, country, valid_from, valid_to);
CREATE INDEX chunk_search_text_idx ON chunk USING GIN (to_tsvector('english', search_text));
