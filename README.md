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
make install
cp .env.example .env
```

Postgres can come from Docker, or from a Postgres install already running on the machine. Local Postgres needs the `pgvector` extension available.

### Local Postgres

```bash
make setup-local
```

This checks the server on port 5432, creates the `tariff` database if needed, enables `vector`, and applies migrations. Override the connection when your local user or password differs:

```bash
make setup-local LOCAL_DATABASE_URL=postgresql://USER:PASSWORD@127.0.0.1:5432/tariff LOCAL_ADMIN_URL=postgresql://USER:PASSWORD@127.0.0.1:5432/postgres
```

### Docker Postgres

```bash
make setup-docker
```

Docker publishes Postgres on host port **5433**, so it can run beside a local server on 5432.

## Commands

```bash
make lint
make test-local    # or make test-docker
make run-local     # or make run-docker
```

Then open `http://127.0.0.1:8000/health`.

`make help` lists the other targets. `make migrate`, `make test` and `make run` use `DATABASE_URL` from the environment or `.env`.

## Source of truth

- [Implementation plan](docs/implementation-plan.md)
- [Branching](docs/decisions/0001-branches.md)
- [Tax-engine holds](docs/decisions/0002-tax-engine-holds.md)

If code and the plan disagree, fix one of them in the same pull request.

Tariff PDFs, gazettes and parsed copies stay in `data/`, which Git ignores. Do not commit those files.
