import os

import asyncpg


def _require_env(name: str) -> str:
    value = os.environ.get(name)
    if not value:
        raise RuntimeError(f"Missing required environment variable: {name}")
    return value


async def get_conn():
    return await asyncpg.connect(
        user=os.environ.get("POSTGRES_USER", "postgres"),
        # No hard-coded password fallback: docker-compose.yml / the host
        # environment must provide POSTGRES_PASSWORD.
        password=_require_env("POSTGRES_PASSWORD"),
        database=os.environ.get("POSTGRES_DB", "database"),
        host=os.environ.get("POSTGRES_HOST", "localhost"),
        port=int(os.environ.get("POSTGRES_PORT", "5435")),
    )


async def get_academic_years():
    conn = await get_conn()
    try:
        rows = await conn.fetch(
            "SELECT id, year_number, title, description, is_active "
            "FROM academic_years ORDER BY display_order"
        )
        return [dict(r) for r in rows]
    finally:
        await conn.close()


async def get_profiles():
    conn = await get_conn()
    try:
        # Public profile fields only; email addresses are never exposed by
        # this unauthenticated endpoint.
        rows = await conn.fetch(
            "SELECT id, username, full_name, role, academic_year FROM profiles"
        )
        return [dict(r) for r in rows]
    finally:
        await conn.close()


async def get_posts():
    conn = await get_conn()
    try:
        rows = await conn.fetch(
            "SELECT id, title, content, category, view_count, created_at "
            "FROM posts WHERE is_published = true ORDER BY created_at DESC"
        )
        return [dict(r) for r in rows]
    finally:
        await conn.close()
