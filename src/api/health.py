from typing import Literal

import psycopg
from fastapi import APIRouter
from fastapi.responses import JSONResponse
from pydantic import BaseModel

from db.settings import database_url

router = APIRouter()

CheckState = Literal["ok", "not_configured", "error"]


class HealthChecks(BaseModel):
    app: CheckState
    database: CheckState
    data_editions: CheckState
    model: CheckState


class HealthResponse(BaseModel):
    status: Literal["ok", "degraded"]
    checks: HealthChecks


def check_database() -> CheckState:
    url = database_url()
    if url is None:
        return "not_configured"
    try:
        with psycopg.connect(url, connect_timeout=3) as conn:
            conn.execute("SELECT 1")
            extension = conn.execute(
                "SELECT 1 FROM pg_extension WHERE extname = 'vector'"
            ).fetchone()
        return "ok" if extension else "error"
    except psycopg.Error:
        return "error"


@router.get("/health", response_model=HealthResponse)
def health() -> HealthResponse | JSONResponse:
    """Report process health.

    The database check runs when DATABASE_URL is set. Tariff editions and
    model access stay `not_configured` until later issues.
    """
    database = check_database()
    payload = HealthResponse(
        status="ok" if database != "error" else "degraded",
        checks=HealthChecks(
            app="ok",
            database=database,
            data_editions="not_configured",
            model="not_configured",
        ),
    )
    if database == "error":
        return JSONResponse(status_code=503, content=payload.model_dump())
    return payload
