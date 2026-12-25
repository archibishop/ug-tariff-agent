import os

import pytest
from fastapi.testclient import TestClient

from api.app import create_app


def test_health_returns_ok_and_unconfigured_later_checks(monkeypatch) -> None:
    monkeypatch.delenv("DATABASE_URL", raising=False)
    client = TestClient(create_app())

    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {
        "status": "ok",
        "checks": {
            "app": "ok",
            "database": "not_configured",
            "data_editions": "not_configured",
            "model": "not_configured",
        },
    }


def test_health_reports_database_ok_when_configured(monkeypatch) -> None:
    url = os.environ.get("DATABASE_URL")
    if not url:
        pytest.skip("DATABASE_URL is not set")

    monkeypatch.setenv("DATABASE_URL", url)
    client = TestClient(create_app())

    response = client.get("/health")

    assert response.status_code == 200
    assert response.json()["checks"]["database"] == "ok"
