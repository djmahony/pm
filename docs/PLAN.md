# Project Plan

## Key decisions

- Single Docker container: multi-stage build (Node builds the Next.js static export, Python image with uv runs FastAPI). App served at http://localhost:8000.
- Next.js uses `output: "export"`; FastAPI serves the exported files at `/` and all API routes live under `/api`.
- Sign in: backend checks hardcoded credentials (`user` / `password`) and sets a signed session cookie (Starlette `SessionMiddleware`). All board and AI routes require the session.
- Database: SQLite. A `users` table and a `boards` table; each board is stored as one JSON blob in the same shape as the frontend's `BoardData`. Created on startup if missing.
- Persistence: the SQLite file lives in a Docker named volume (`pm-data`) mounted at `/app/data`, so data survives restarts and rebuilds.
- Columns are fixed (5) and can only be renamed. Cards can be added, edited, moved and deleted.
- Frontend saves by sending the whole board (`PUT /api/board`).
- AI: OpenRouter via the `openai` Python SDK, model `openai/gpt-oss-120b`. The AI returns Structured Outputs: a reply message plus a list of operations (`create_card`, `update_card`, `move_card`). The backend validates and applies them; any invalid operation leaves the board unchanged.
- Chat history is kept in frontend state and sent with each request (not persisted).
- Scripts: `scripts/start.sh` and `scripts/stop.sh` only. Windows users run them from Git Bash.

---

## Part 1: Plan

- [x] Review AGENTS.md and existing frontend
- [x] Write `frontend/AGENTS.md` describing the existing code
- [x] Enrich this plan with substeps, tests and success criteria
- [x] User reviews and approves the plan

Success criteria: user approves this document.

---

## Part 2: Scaffolding

- [x] `backend/` uv project (`pyproject.toml`, `uv.lock`) with FastAPI and uvicorn
- [x] `backend/app/main.py`: `GET /api/health` returns `{"status": "ok"}`; serves a placeholder `static/index.html` at `/`
- [x] `Dockerfile` at project root; `.dockerignore`
- [x] `scripts/start.sh`: build image, run container on port 8000 with `--env-file .env` and the `pm-data` volume, detached
- [x] `scripts/stop.sh`: stop and remove the container
- [x] pytest set up in backend with a test for `/api/health`
- [x] Update `backend/AGENTS.md` and `scripts/AGENTS.md`; minimal root README

Tests:
- pytest: `/api/health` returns 200 and expected body
- Manual: `scripts/start.sh` then `curl localhost:8000/` returns the hello world HTML and `curl localhost:8000/api/health` returns ok; `scripts/stop.sh` stops it

Success criteria: container builds and runs from the start script; both the static page and the API call work; stop script cleanly stops it.

---

## Part 3: Add in Frontend

- [ ] Set `output: "export"` in `next.config.ts`
- [ ] Dockerfile: Node stage runs `npm ci && npm run build`; copy `frontend/out` into the Python image as the static directory
- [ ] FastAPI mounts the static export at `/` (after API routes)
- [ ] Point Playwright at the container (`http://localhost:8000`) instead of `next dev`
- [ ] Remove the placeholder HTML

Tests:
- Existing Vitest unit tests pass
- Playwright e2e (load board, add card, drag card between columns) passes against the container
- pytest: `/` returns HTML containing the app; `/api/health` still works

Success criteria: http://localhost:8000 shows the demo Kanban board from the container and all tests pass.

---

## Part 4: Fake user sign in

- [ ] Backend: `POST /api/login` (checks `user` / `password`, sets session), `POST /api/logout` (clears session), `GET /api/me` (returns username or 401)
- [ ] `SessionMiddleware` with a secret from `SESSION_SECRET` env var (added to `.env`)
- [ ] Frontend: on load, call `/api/me`; show a login form if 401, otherwise the board
- [ ] Login form styled with the color scheme; shows an error on bad credentials
- [ ] Logout button in the board header

Tests:
- pytest: login success sets cookie; wrong credentials return 401; `/api/me` with and without session; logout clears session
- Vitest: login form renders, submits, shows error on failure
- Playwright: visit `/` shows login; bad credentials show error; good credentials show board; logout returns to login

Success criteria: the board is only visible after signing in, and logging out returns to the login screen.

---

## Part 5: Database modeling

- [ ] Write `docs/DATABASE.md` covering:
  - `users` (`id`, `username` unique, `created_at`)
  - `boards` (`id`, `user_id` unique FK, `data` JSON text, `updated_at`)
  - Board JSON shape (`columns`, `cards`), matching the frontend `BoardData`
  - DB file location (`/app/data/pm.db` in the volume), created on startup if missing
  - Seeding: `user` row created on startup; a new user's board starts from the default 5 columns and 8 sample cards
- [ ] User reviews and signs off

Success criteria: user approves `docs/DATABASE.md`.

---

## Part 6: Backend board API

- [ ] `backend/app/db.py`: create tables if missing, seed `user`, get/save board (stdlib `sqlite3`)
- [ ] Pydantic models for `Board`, `Column`, `Card`
- [ ] `GET /api/board`: returns the signed-in user's board (creating the default if none)
- [ ] `PUT /api/board`: validates and saves the full board; returns it
- [ ] DB path configurable via `DB_PATH` env var (tests use a temp file)

Tests (pytest):
- DB file and tables created when missing
- First `GET` returns the default board
- `PUT` then `GET` round-trips changes (rename column, add/move/edit/delete card)
- Invalid board body returns 422
- Both routes return 401 without a session
- Data persists across app restarts (new app instance on the same DB file)

Success criteria: all backend tests pass; board data persists in SQLite per user.

---

## Part 7: Frontend + Backend

- [ ] Frontend loads the board from `GET /api/board` after sign in
- [ ] Every change (rename, add, edit, move, delete) updates local state and calls `PUT /api/board`
- [ ] Add card editing: edit a card's title and details inline
- [ ] Remove `initialData` from the frontend (default board now comes from the backend)

Tests:
- Vitest: board renders data from a mocked API; each action triggers a save with the expected board; card edit works
- Playwright (against container): make each kind of change, reload the page, confirm the change persisted; restart the container and confirm it still persisted

Success criteria: the board is fully persistent across reloads and container restarts.

---

## Part 8: AI connectivity

- [ ] Add `openai` SDK; client with `base_url=https://openrouter.ai/api/v1` and `OPENROUTER_API_KEY`
- [ ] `backend/app/ai.py` with a simple chat completion function using `openai/gpt-oss-120b`
- [ ] Temporary `GET /api/ai/test` that asks "What is 2+2?" and returns the answer

Tests:
- pytest (live, run on demand with the real key): ask "2+2" and assert the answer contains "4"
- Manual: call the endpoint from the running container

Success criteria: the container makes a real OpenRouter call and gets a correct response.

---

## Part 9: AI with board context and Structured Outputs

- [ ] `POST /api/chat` with body `{ message, history }`
- [ ] System prompt explains the board and the allowed operations; request includes the current board JSON, history and the new message
- [ ] Structured Output schema (JSON schema, strict): `{ reply: string, operations: [...] }` where each operation is one of:
  - `create_card { column_id, title, details }`
  - `update_card { card_id, title, details }`
  - `move_card { card_id, column_id, position }`
- [ ] Apply operations in order to a copy of the board; if any references an unknown id, discard all and keep the board unchanged
- [ ] Save the board if changed; respond with `{ reply, board, board_changed }`
- [ ] Remove the temporary `/api/ai/test` route
- [ ] Confirm the model supports Structured Outputs on OpenRouter; pin a provider if needed

Tests:
- pytest unit tests for applying each operation type, multiple operations, and invalid operations (OpenRouter mocked)
- pytest for `/api/chat` with the AI mocked: reply only; reply plus changes saved to DB; 401 without session
- pytest live (on demand): ask the AI to create a card and confirm it appears on the board

Success criteria: chat requests return a reply, and requested card changes are reliably applied and saved.

---

## Part 10: AI chat sidebar

- [ ] Sidebar on the board page: message list, input, send button (purple), loading state
- [ ] Sends `{ message, history }` to `/api/chat`; appends the reply to the conversation
- [ ] If `board_changed`, replace the board state with the returned board
- [ ] Sidebar can be opened and collapsed; styled with the color scheme

Tests:
- Vitest: sending a message shows the user message and the AI reply (API mocked); board updates when `board_changed` is true
- Playwright (live AI, run on demand): ask the AI to add a card and see it appear on the board without reload

Success criteria: a user can chat with the AI, and asking it to create, edit or move cards updates the board immediately.
