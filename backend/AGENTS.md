# Backend

Python FastAPI app, managed with uv (Python 3.15).

- `app/main.py` - FastAPI app. API routes under `/api`; static files from `static/` mounted at `/` (mounted last so API routes take priority)
- `static/` - files served at `/` (placeholder hello world page for now)
- `tests/` - pytest tests using FastAPI's TestClient

## Routes

- `GET /api/health` - returns `{"status": "ok"}`

## Commands

Run from `backend/`:

- `uv run pytest` - run tests
- `uv run uvicorn app.main:app --reload` - run locally on port 8000
