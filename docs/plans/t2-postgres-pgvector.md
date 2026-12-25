# T2. Add Postgres, pgvector and migrations

## Goal

Create the database tables named in the implementation plan.

## Done when

- Migrations create every planned table
- Tariff codes are stored as text
- The `vector` extension is installed
- A second migration run applies nothing
- `/health` reports the database when `DATABASE_URL` is set
- Setup can use Docker Postgres or a local Postgres install

## Not included

- Loading tariff rows
- Embedding chunks
- Model client
- Schema inspection tests. Migrations own the table definitions.
