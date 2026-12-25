# Agent instructions

## Branches

- Cut feature branches from `develop`.
- Open pull requests into `develop`.
- Leave `main` for releases from `develop`.

## Commands

```bash
make install
make setup-local    # or make setup-docker
make lint
make test-local     # or make test-docker
make run-local      # or make run-docker
```

Set `PYTHONDONTWRITEBYTECODE=1` when running tests.

## Rules

- The implementation plan in `docs/implementation-plan.md` is the source of truth. If code and the plan disagree, fix one of them in the same pull request.
- Do not commit tariff PDFs, gazettes, or a full parsed copy of the tariff.
- Do not put API keys in the repository.
- Rates, tax sums, code existence and quote checks belong in ordinary code. The model does not calculate tax.
- Do not start T7, T8 or T9 until `docs/decisions/0002-tax-engine-holds.md` is resolved in the plan.
- One issue at a time. Merge it before starting the next, until plans can declare dependencies.
- Keep a pull request under about 300 changed lines, excluding the plan document itself.
