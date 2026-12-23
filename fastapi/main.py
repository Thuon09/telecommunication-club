from fastapi import FastAPI, Response
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from starlette.status import *
from db import *

app = FastAPI(title="Telecom Web API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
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
    except Exception as exc:
        return JSONResponse(
            status_code=503,
            content={"status": "error", "database": str(exc)},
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
