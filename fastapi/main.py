import logging
import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from db import get_academic_years, get_conn, get_posts, get_profiles

logger = logging.getLogger("telecom_api")

app = FastAPI(title="Telecom Web API", version="1.0.0")

# Comma-separated list of browser origins allowed to call this API, e.g.
#   CORS_ORIGINS=http://localhost:8080,https://thuon09.github.io
# Defaults to local Flutter web dev servers only.
_allowed_origins = [
    origin.strip()
    for origin in os.environ.get(
        "CORS_ORIGINS", "http://localhost:8080,http://localhost:3000"
    ).split(",")
    if origin.strip()
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=_allowed_origins,
    allow_credentials=False,
    allow_methods=["GET"],
    allow_headers=["*"],
)


@app.get("/")
async def root():
    return {"message": "Telecom Web Backend API is running"}


@app.get("/health")
async def health():
    try:
        conn = await get_conn()
        try:
            await conn.fetchval("SELECT 1")
        finally:
            await conn.close()
        return {"status": "ok", "database": "connected"}
    except Exception:
        # Log the details server-side; never return exception text (it can
        # contain host names, ports or credential hints) to the caller.
        logger.exception("Health check failed")
        return JSONResponse(
            status_code=503,
            content={"status": "error", "database": "unavailable"},
        )


@app.get("/academic_years")
async def api_get_academic_years():
    return await get_academic_years()


@app.get("/profiles")
async def api_get_profiles():
    return await get_profiles()


@app.get("/posts")
async def api_get_posts():
    return await get_posts()
