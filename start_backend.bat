@echo off
REM Quick startup script for Windows development
REM Runs the FastAPI backend locally (requires PostgreSQL running)

set "SCRIPT_DIR=%~dp0"
set "BACKEND_DIR=%SCRIPT_DIR%backend"

echo [1/3] Activating virtual environment...
call "%BACKEND_DIR%\venv\Scripts\activate.bat"

echo [2/3] Running database migrations...
cd /d "%BACKEND_DIR%"
alembic upgrade head

echo [3/3] Starting FastAPI backend...
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
