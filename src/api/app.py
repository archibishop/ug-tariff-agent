from fastapi import FastAPI

from api.health import router as health_router


def create_app() -> FastAPI:
    app = FastAPI(
        title="Uganda customs tariff agent",
        description=(
            "Returns an East African tariff code, Uganda import taxes, "
            "and the legal text behind them."
        ),
        version="0.1.0",
    )
    app.include_router(health_router)
    return app


app = create_app()
