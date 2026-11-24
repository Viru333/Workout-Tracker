import os
import sys

# Ensure backend root is in sys.path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from fastapi.testclient import TestClient
from app.main import app
from app.core.config import settings
from app.db.database import engine
from sqlalchemy import text

print("=" * 60)
print("RUNNING END-TO-END VERTICAL SLICE INTEGRATION TEST")
print("=" * 60)

# Step 1: Verify PostgreSQL connection & Health endpoint
with TestClient(app) as client:
    health_resp = client.get("/health")
    assert health_resp.status_code == 200, f"Health check failed: {health_resp.text}"
    health_data = health_resp.json()
    assert health_data["status"] == "healthy"
    assert health_data["database"] == "connected"
    print(" [1/8] Health check passed: API healthy & PostgreSQL connected")

    # Step 2: Authenticate as initial admin
    login_resp = client.post("/api/v1/auth/login", json={
        "email": settings.INITIAL_ADMIN_EMAIL,
        "password": settings.INITIAL_ADMIN_PASSWORD,
    })
    assert login_resp.status_code == 200, f"Login failed: {login_resp.text}"
    token = login_resp.json()["access_token"]
    headers = {"Authorization": f"Bearer {token}"}
    print(f" [2/8] Authenticated as {settings.INITIAL_ADMIN_EMAIL}")

    # Step 3: Browse seeded exercise library
    ex_resp = client.get("/api/v1/exercises?limit=5", headers=headers)
    assert ex_resp.status_code == 200
    exercises = ex_resp.json()
    assert len(exercises) > 0, "No seeded exercises found!"
    target_exercise = exercises[0]
    print(f" [3/8] Exercise library seeded: Found '{target_exercise['name']}' ({target_exercise['muscle_group']})")

    # Step 4: Create a routine
    routine_resp = client.post("/api/v1/routines", json={
        "name": "Integration Test Push Routine",
        "description": "Full compound push session",
        "exercises": [
            {
                "exercise_id": target_exercise["id"],
                "planned_sets": 3,
                "target_reps": 10,
                "order_index": 0,
            }
        ]
    }, headers=headers)
    assert routine_resp.status_code == 201, f"Routine creation failed: {routine_resp.text}"
    routine = routine_resp.json()
    routine_id = routine["id"]
    print(f" [4/8] Created routine '{routine['name']}' (ID: {routine_id})")

    # Step 5: Start active workout from routine
    start_resp = client.post("/api/v1/workouts/start", json={
        "source_routine_id": routine_id,
        "name": "Live Workout Run",
    }, headers=headers)
    assert start_resp.status_code == 201, f"Workout start failed: {start_resp.text}"
    session = start_resp.json()
    session_id = session["id"]
    assert session["status"] == "active"
    assert len(session["workout_exercises"]) > 0
    workout_exercise = session["workout_exercises"][0]
    we_id = workout_exercise["id"]
    print(f" [5/8] Started active workout (ID: {session_id}) with exercise '{workout_exercise['exercise_name_snapshot']}'")

    # Step 6: Record multiple sets
    set1_resp = client.post(f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets", json={
        "set_number": 1,
        "weight_kg": 100.0,
        "reps": 10,
        "is_completed": True,
    }, headers=headers)
    assert set1_resp.status_code == 201
    set1 = set1_resp.json()

    set2_resp = client.post(f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets", json={
        "set_number": 2,
        "weight_kg": 105.0,
        "reps": 8,
        "is_completed": True,
    }, headers=headers)
    assert set2_resp.status_code == 201
    print(f" [6/8] Recorded sets: Set 1: 100kg x 10, Set 2: 105kg x 8 (saved immediately to DB)")

    # Step 7: Complete workout session
    finish_resp = client.post(f"/api/v1/workouts/{session_id}/finish", headers=headers)
    assert finish_resp.status_code == 200
    completed = finish_resp.json()
    assert completed["status"] == "completed"
    assert completed["finished_at"] is not None
    print(f" [7/8] Workout completed: Finished at {completed['finished_at']}")

# Step 8: Simulate full backend restart & verify data persists in PostgreSQL
print("\nSimulating full API server restart...")
with TestClient(app) as new_client:
    # Re-login with fresh client
    login_resp = new_client.post("/api/v1/auth/login", json={
        "email": settings.INITIAL_ADMIN_EMAIL,
        "password": settings.INITIAL_ADMIN_PASSWORD,
    })
    new_token = login_resp.json()["access_token"]
    new_headers = {"Authorization": f"Bearer {new_token}"}

    # Query history
    hist_resp = new_client.get("/api/v1/workouts/history", headers=new_headers)
    assert hist_resp.status_code == 200
    history = hist_resp.json()
    matching = [h for h in history if h["id"] == session_id]
    assert len(matching) == 1, "Persisted workout session not found in history!"
    saved = matching[0]
    assert saved["status"] == "completed"
    assert saved["total_sets"] == 2
    assert saved["total_volume_kg"] == (100.0 * 10 + 105.0 * 8)
    print(f" [8/8] PERSISTENCE VERIFIED across server restart:")
    print(f"       Session ID: {saved['id']}")
    print(f"       Total Sets: {saved['total_sets']}")
    print(f"       Total Volume: {saved['total_volume_kg']} kg")

print("=" * 60)
print("ALL INTEGRATION ACCEPTANCE CHECKS PASSED SUCCESSFULLY!")
print("=" * 60)
