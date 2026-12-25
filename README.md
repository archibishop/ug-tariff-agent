# Uganda customs tariff agent

Takes a plain product description and returns the 8-digit East African tariff code, Uganda’s import duty and taxes, and the legal text behind them. When a deciding fact is missing it asks one question. When it cannot be sure, it refers the user to a licensed customs agent.

This repository is at **T2**: Postgres, pgvector, and the planned tables.

## Branches

| Branch | Role |
| --- | --- |
| `develop` | Integration branch. Feature pull requests merge here. |
| `main` | Release branch. Updated from `develop` when a milestone is ready to keep. |

Work happens on a short-lived feature branch cut from `develop`.

## Setup

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -e ".[dev]"
```

## Commands

Start Postgres with pgvector, then migrate:

```bash
docker compose up -d db
export DATABASE_URL=postgresql://tariff:tariff@127.0.0.1:5432/tariff
python -m db.migrate
```

```bash
ruff check src tests
pytest
uvicorn api.app:app --app-dir src --reload
```

Then open `http://127.0.0.1:8000/health`.

## Source of truth

- [Implementation plan](docs/implementation-plan.md)
- [Branching](docs/decisions/0001-branches.md)
- [Tax-engine holds](docs/decisions/0002-tax-engine-holds.md)

If code and the plan disagree, fix one of them in the same pull request.

Tariff PDFs, gazettes and parsed copies stay in `data/`, which Git ignores. Do not commit those files.
