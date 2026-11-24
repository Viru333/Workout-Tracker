@echo off
REM Run backend tests (requires PostgreSQL test database)
REM Create test DB first: createdb gymtracker_test

set "SCRIPT_DIR=%~dp0"
set "BACKEND_DIR=%SCRIPT_DIR%backend"

call "%BACKEND_DIR%\venv\Scripts\activate.bat"
cd /d "%BACKEND_DIR%"

set TEST_DATABASE_URL=postgresql://gymuser:gympassword@localhost:5432/gymtracker_test
pytest tests/ -v --tb=short
