# Gym Progress Tracker

A full-stack personal gym progress tracker built with Flutter (Android) + FastAPI + PostgreSQL.

## Architecture

```
gym-progress-tracker/
├── frontend/          # Flutter Android app (Dart, Riverpod, Material 3)
├── backend/           # FastAPI Python API
│   ├── app/
│   │   ├── api/       # REST endpoints (auth, exercises, routines, workouts)
│   │   ├── core/      # Config, security (JWT, bcrypt)
│   │   ├── db/        # Database engine, seed data
│   │   ├── models/    # SQLAlchemy ORM models
│   │   ├── schemas/   # Pydantic request/response schemas
│   │   └── repositories/  # CRUD operations
│   ├── migrations/    # Alembic schema migrations
│   ├── tests/         # Pytest test suite
│   └── requirements.txt
├── docker-compose.yml # PostgreSQL + Backend containers
├── .env.example       # Environment variable template
└── README.md
```

## Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter 3.x, Dart, Riverpod, GoRouter, Dio, FL Chart |
| Backend | Python 3.12, FastAPI, SQLAlchemy 2.x, Pydantic 2.x |
| Auth | JWT (python-jose), bcrypt (passlib) |
| Database | PostgreSQL 16 (Docker) |
| Migrations | Alembic |
| Infrastructure | Docker Compose |

## Prerequisites

- **Docker Desktop** — for PostgreSQL (or install PostgreSQL directly)
- **Python 3.12** — `py -3.12 --version`
- **Flutter SDK** — `flutter --version`
- **Android SDK** — via Android Studio
- **Git** — `git --version`

## Quick Start

### 1. Clone and configure

```bash
git clone <your-repo>
cd gym-progress-tracker
cp .env.example .env
```

Edit `.env` and set:
- `POSTGRES_PASSWORD` — a strong database password; use the same value in `DATABASE_URL`
- `DATABASE_URL` — for Docker Compose, use host `db`; for running the backend directly, use host `localhost`
- `SECRET_KEY` — run: `python -c "import secrets; print(secrets.token_hex(32))"`
- `INITIAL_ADMIN_PASSWORD` — your login password

For Render, add `DATABASE_URL`, `SECRET_KEY`, `INITIAL_ADMIN_EMAIL`, `INITIAL_ADMIN_PASSWORD`, and `INITIAL_ADMIN_NAME` under the service's **Environment** settings. Render reads those hosted environment variables; it does not use your local `.env` file.

### 2. Start PostgreSQL and Backend (Docker)

```bash
# Start containers
docker compose up -d

# Apply migrations (first time, or after schema changes)
docker compose exec backend alembic upgrade head

# Check health
curl http://localhost:8000/health
```

The backend seed data (exercise library) and admin user are created automatically on first startup.

### 3. Start Backend Locally (without Docker)

If Docker is not available, run the backend directly:

```bash
cd backend

# Create virtual environment with Python 3.12
py -3.12 -m venv venv
venv\Scripts\activate      # Windows
# source venv/bin/activate # Linux/Mac

pip install -r requirements.txt

# Configure environment
copy ..\.env.example .env
# Edit .env — set DATABASE_URL to point to your local PostgreSQL

# Apply migrations
alembic upgrade head

# Start the server
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Or use the convenience script: `start_backend.bat`

### 4. Run Flutter (Physical Android Phone)

#### Find your laptop's LAN IP

```powershell
# Windows
ipconfig | findstr /i "IPv4"
# Look for the address like 192.168.1.X on your Wi-Fi adapter
```

> ⚠️ Your phone and laptop must be on the **same Wi-Fi network**.

#### Run with the LAN IP configured

```bash
cd frontend

# Install dependencies
flutter pub get

# Run with your laptop's LAN IP
flutter run --dart-define=API_BASE_URL=http://192.168.1.100:8000
```

Replace `192.168.1.100` with your actual LAN IP. This is the **only** configuration change needed when connecting a physical phone.

#### Run on Android Emulator

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

`10.0.2.2` is the fixed emulator address that maps to localhost on the host machine.

## Network Configuration

| Client | API Base URL |
|--------|-------------|
| Physical Android phone (same Wi-Fi) | `http://YOUR_LAN_IP:8000` |
| Android Emulator | `http://10.0.2.2:8000` |
| Backend → PostgreSQL (Docker) | `postgresql://user:pass@db:5432/gymtracker` |
| Backend (local) → PostgreSQL | `postgresql://user:pass@localhost:5432/gymtracker` |

> **Note:** The app uses HTTP for local development. HTTP (cleartext) is explicitly allowed in the Android manifest for development. Use HTTPS + a reverse proxy for production.

## First Login

The initial admin credentials come from `INITIAL_ADMIN_EMAIL` and `INITIAL_ADMIN_PASSWORD` in `.env` (or the deployment environment). The admin is created on first startup only.

## API Documentation

FastAPI provides interactive Swagger docs:
- **Swagger UI:** http://localhost:8000/api/v1/docs
- **ReDoc:** http://localhost:8000/api/v1/redoc
- **Health:** http://localhost:8000/health

## Endpoints Summary

```
POST   /api/v1/auth/login          Login
GET    /api/v1/auth/me             Current user

GET    /api/v1/exercises           List/search exercises
POST   /api/v1/exercises           Create custom exercise
GET    /api/v1/exercises/{id}      Exercise detail

GET    /api/v1/routines            List routines
POST   /api/v1/routines            Create routine
GET    /api/v1/routines/{id}       Routine detail
PUT    /api/v1/routines/{id}       Update routine
DELETE /api/v1/routines/{id}       Delete routine
POST   /api/v1/routines/{id}/exercises        Add exercise
DELETE /api/v1/routines/{id}/exercises/{eid}  Remove exercise

POST   /api/v1/workouts/start                     Start workout
GET    /api/v1/workouts/active                     Get active workout
GET    /api/v1/workouts/history                    Workout history
GET    /api/v1/workouts/dashboard                  Dashboard stats
POST   /api/v1/workouts/{sid}/finish               Finish workout
DELETE /api/v1/workouts/{sid}/discard              Discard workout
POST   /api/v1/workouts/{sid}/exercises            Add exercise to workout
POST   /api/v1/workouts/{sid}/exercises/{eid}/sets Add set
PUT    /api/v1/workouts/{sid}/exercises/{eid}/sets/{setid}  Update set
DELETE /api/v1/workouts/{sid}/exercises/{eid}/sets/{setid}  Delete set
GET    /api/v1/workouts/progress/exercise/{eid}    Exercise progress
```

## Running Tests

### Backend Tests (requires PostgreSQL)

Create the test database:
```bash
# Using Docker
docker compose exec db psql -U gymuser -c "CREATE DATABASE gymtracker_test;"

# Or locally
createdb -U gymuser gymtracker_test
```

Run tests:
```bash
cd backend
venv\Scripts\activate

set TEST_DATABASE_URL=postgresql://gymuser:gympassword@localhost:5432/gymtracker_test
pytest tests/ -v --tb=short
```

Or use: `run_tests.bat`

### Flutter Analysis

```bash
cd frontend
flutter pub get
flutter analyze
flutter test
```

## Database Schema

```
users                   - User accounts (email, hashed_password, weight_unit)
exercises               - Exercise library (name, muscle_group, type, is_custom)
routines                - Workout templates
routine_exercises       - Ordered exercises in a routine (planned_sets, target_reps)
workout_sessions        - Individual workout instances (active/completed)
workout_exercises       - Exercises performed in a session (name snapshot)
exercise_sets           - Individual sets (weight_kg, reps, is_completed)
```

Key constraints:
- **Partial unique index** enforces one active session per user at the database level
- **Foreign keys with CASCADE** ensure no orphaned records
- **Check constraints** on set_number, weight, reps
- **UTC timestamps** throughout; local time conversion in Flutter

## Alembic Migrations

```bash
# Apply all migrations
alembic upgrade head

# Check current version
alembic current

# Generate a new migration (after model changes)
alembic revision --autogenerate -m "describe your change"

# Downgrade one step
alembic downgrade -1
```

## Docker Commands

```bash
# Start everything
docker compose up -d

# View logs
docker compose logs -f backend
docker compose logs -f db

# Stop (preserves data)
docker compose down

# Stop and remove containers (preserves volume)
docker compose down

# Apply migrations inside container
docker compose exec backend alembic upgrade head

# Access database
docker compose exec db psql -U gymuser -d gymtracker
```

## Database Backup and Restore

```bash
# Backup
docker compose exec db pg_dump -U gymuser gymtracker > backup_$(date +%Y%m%d).sql

# Restore
docker compose exec -T db psql -U gymuser gymtracker < backup_20261124.sql

# Windows backup
docker compose exec db pg_dump -U gymuser gymtracker > backup.sql
```

> ⚠️ **Never** run `docker compose down -v` — that deletes the volume and all your data.

## Firewall Requirements

For the physical phone connection, ensure Windows Firewall allows port **8000** inbound:

```powershell
# Allow inbound on port 8000 (run as Administrator)
netsh advfirewall firewall add rule name="GymTracker API" dir=in action=allow protocol=TCP localport=8000
```

## Troubleshooting

| Problem | Solution |
|---------|----------|
| "Connection refused" on phone | Check LAN IP, firewall port 8000 open |
| "Invalid credentials" | Check `.env` INITIAL_ADMIN_PASSWORD, restart backend |
| "Active session already exists" | Resume or discard the existing session from home screen |
| Backend won't start | Check DATABASE_URL in `.env`, PostgreSQL running |
| Alembic migration error | Ensure clean DB, run `alembic upgrade head` |
| Flutter build fails | Run `flutter pub get`, check `flutter doctor` |
| "10.0.2.2 refused" (emulator) | Ensure backend is bound to `0.0.0.0`, not `127.0.0.1` |

## Security Notes

- **Development:** HTTP is allowed for LAN testing. Not for production.
- **Production:** Add HTTPS via nginx/Caddy reverse proxy, restrict CORS origins, use strong SECRET_KEY.
- **Passwords:** Hashed with bcrypt. Never stored in plaintext.
- **Tokens:** JWT, 7-day expiry by default. Configurable.
- **Database:** Not exposed to network (port bound to 127.0.0.1 only).

## Known Limitations (MVP)

1. **No session deletion endpoint** — history entries cannot be deleted yet (UI shows placeholder)
2. **Single user** — no registration flow; admin only. Extend `crud.create_user()` for multi-user.
3. **Weight units** — stored as kg internally. Display-only unit conversion planned.
4. **No offline mode** — requires network connection to the backend.
5. **No push notifications** for workout reminders.

## Next Priority Improvements

1. **Add session delete endpoint** — `DELETE /api/v1/workouts/{id}` and wire up UI
2. **User registration** — add `POST /api/v1/auth/register` for self-service accounts
3. **Weight unit display** — convert kg↔lbs in the UI based on user preference
4. **Production deployment** — Dockerfile for production build, nginx reverse proxy, HTTPS
5. **Offline persistence** — cache active workout in local storage for app restarts
