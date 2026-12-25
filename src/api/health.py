from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel

router = APIRouter()

CheckState = Literal["ok", "not_configured"]


class HealthChecks(BaseModel):
    app: CheckState
    database: CheckState
    data_editions: CheckState
    model: CheckState


class HealthResponse(BaseModel):
    status: Literal["ok"]
    checks: HealthChecks


@router.get("/health", response_model=HealthResponse)
def health() -> HealthResponse:
    """Report process health.

    Database, tariff editions and model access are wired in later issues.
    Until then those checks stay `not_configured` so T1 can still pass.
    """
    return HealthResponse(
        status="ok",
        checks=HealthChecks(
            app="ok",
            database="not_configured",
            data_editions="not_configured",
            model="not_configured",
        ),
    )
