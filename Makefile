# Local commands for the tariff agent.
# Copy .env.example to .env to override the database URLs.

ifneq (,$(wildcard .env))
include .env
export
endif

PYTHON ?= $(if $(wildcard .venv/bin/python),.venv/bin/python,python)
PYTHONDONTWRITEBYTECODE ?= 1
export PYTHONDONTWRITEBYTECODE

LOCAL_DB_HOST ?= 127.0.0.1
LOCAL_DB_PORT ?= 5432
LOCAL_DB_NAME ?= tariff
LOCAL_DB_USER ?= $(USER)
LOCAL_DATABASE_URL ?= postgresql://$(LOCAL_DB_USER)@$(LOCAL_DB_HOST):$(LOCAL_DB_PORT)/$(LOCAL_DB_NAME)
LOCAL_ADMIN_URL ?= postgresql://$(LOCAL_DB_USER)@$(LOCAL_DB_HOST):$(LOCAL_DB_PORT)/postgres

DOCKER_DB_PORT ?= 5433
DOCKER_DATABASE_URL ?= postgresql://tariff:tariff@127.0.0.1:$(DOCKER_DB_PORT)/tariff

.PHONY: help install db-local db-docker db-docker-down migrate test lint run \
	setup-local setup-docker run-local run-docker test-local test-docker

help:
	@echo "Setup"
	@echo "  make install         Install the package and development tools"
	@echo "  make setup-local     Use the Postgres already running on this machine, then migrate"
	@echo "  make setup-docker    Start Postgres in Docker on port $(DOCKER_DB_PORT), then migrate"
	@echo ""
	@echo "Database"
	@echo "  make db-local        Check local Postgres and enable pgvector"
	@echo "  make db-docker       Start the Docker Postgres service"
	@echo "  make db-docker-down  Stop the Docker Postgres service"
	@echo "  make migrate         Apply migrations to DATABASE_URL"
	@echo ""
	@echo "App"
	@echo "  make lint            Run Ruff"
	@echo "  make test            Run tests against DATABASE_URL"
	@echo "  make run             Start the API with DATABASE_URL"
	@echo "  make run-local       Start the API against local Postgres"
	@echo "  make run-docker      Start the API against Docker Postgres"
	@echo "  make test-local      Migrate and test against local Postgres"
	@echo "  make test-docker     Migrate and test against Docker Postgres"

install:
	$(PYTHON) -m pip install -e ".[dev]"

db-local:
	@command -v psql >/dev/null || { echo "psql is required for local Postgres. Use make db-docker if you prefer Docker."; exit 1; }
	@command -v pg_isready >/dev/null || { echo "pg_isready is required for local Postgres."; exit 1; }
	@pg_isready -h $(LOCAL_DB_HOST) -p $(LOCAL_DB_PORT)
	@psql "$(LOCAL_ADMIN_URL)" -v ON_ERROR_STOP=1 -c "SELECT 1" >/dev/null 2>&1 \
		|| { echo "Could not connect with LOCAL_ADMIN_URL. Set LOCAL_DB_USER, LOCAL_DATABASE_URL and LOCAL_ADMIN_URL for your local Postgres."; exit 1; }
	@psql "$(LOCAL_ADMIN_URL)" -v ON_ERROR_STOP=1 -tc "SELECT 1 FROM pg_database WHERE datname = '$(LOCAL_DB_NAME)'" | grep -q 1 \
		|| psql "$(LOCAL_ADMIN_URL)" -v ON_ERROR_STOP=1 -c "CREATE DATABASE $(LOCAL_DB_NAME);"
	@psql "$(LOCAL_DATABASE_URL)" -v ON_ERROR_STOP=1 -c "CREATE EXTENSION IF NOT EXISTS vector;" >/dev/null
	@echo "Local Postgres is ready: $(LOCAL_DATABASE_URL)"

db-docker:
	@command -v docker >/dev/null || { echo "Docker is required for make db-docker. Use make db-local for a local Postgres."; exit 1; }
	DOCKER_DB_PORT=$(DOCKER_DB_PORT) docker compose up -d db
	@echo "Waiting for Docker Postgres on port $(DOCKER_DB_PORT)..."
	@ready=0; \
	for i in $$(seq 1 30); do \
		if DOCKER_DB_PORT=$(DOCKER_DB_PORT) docker compose exec -T db pg_isready -U tariff -d tariff >/dev/null; then \
			ready=1; break; \
		fi; \
		sleep 1; \
	done; \
	if [ "$$ready" -ne 1 ]; then echo "Docker Postgres did not become ready."; exit 1; fi
	@echo "Docker Postgres is ready: $(DOCKER_DATABASE_URL)"

db-docker-down:
	@command -v docker >/dev/null || { echo "Docker is required for make db-docker-down."; exit 1; }
	DOCKER_DB_PORT=$(DOCKER_DB_PORT) docker compose down

migrate:
	@test -n "$(DATABASE_URL)" || { echo "Set DATABASE_URL, or run make setup-local or make setup-docker."; exit 1; }
	$(PYTHON) -m db.migrate

lint:
	$(PYTHON) -m ruff check src tests

test:
	@test -n "$(DATABASE_URL)" || { echo "Set DATABASE_URL, or run make test-local or make test-docker."; exit 1; }
	$(PYTHON) -m pytest

run:
	@test -n "$(DATABASE_URL)" || { echo "Set DATABASE_URL, or run make run-local or make run-docker."; exit 1; }
	$(PYTHON) -m uvicorn api.app:app --app-dir src --reload --host 127.0.0.1 --port 8000

setup-local: db-local
	$(MAKE) migrate DATABASE_URL="$(LOCAL_DATABASE_URL)"

setup-docker: db-docker
	$(MAKE) migrate DATABASE_URL="$(DOCKER_DATABASE_URL)"

run-local:
	$(MAKE) run DATABASE_URL="$(LOCAL_DATABASE_URL)"

run-docker:
	$(MAKE) run DATABASE_URL="$(DOCKER_DATABASE_URL)"

test-local: setup-local
	$(MAKE) test DATABASE_URL="$(LOCAL_DATABASE_URL)"

test-docker: setup-docker
	$(MAKE) test DATABASE_URL="$(DOCKER_DATABASE_URL)"
