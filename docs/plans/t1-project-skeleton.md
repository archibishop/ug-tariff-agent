# T1. Create the project skeleton and CI

## Goal

Give the repository a runnable FastAPI app, lint, tests and CI so later issues have a place to land.

## Done when

- `ruff check src tests` passes
- `pytest` passes
- `GET /health` returns `status: ok`

## Included

- Repository layout from the implementation plan
- `develop` as the merge branch
- Health check that reports later dependencies as `not_configured`
- Plan, branching decision and tax-engine holds in `docs/`

## Not included

- Postgres and migrations (T2)
- Model client (T3)
- Tariff parsing or tax calculation
