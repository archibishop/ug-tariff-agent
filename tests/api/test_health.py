from fastapi.testclient import TestClient

from api.app import create_app


def test_health_returns_ok_and_unconfigured_later_checks() -> None:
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
