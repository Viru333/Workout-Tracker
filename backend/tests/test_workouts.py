def test_start_empty_workout(client, auth_headers):
    response = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    assert response.status_code == 201
    data = response.json()
    assert data["status"] == "active"
    assert data["finished_at"] is None


def test_cannot_start_duplicate_active_session(client, auth_headers):
    client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    response = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    assert response.status_code == 409


def test_get_active_workout(client, auth_headers):
    client.post("/api/v1/workouts/start", json={"name": "Morning Session"}, headers=auth_headers)
    response = client.get("/api/v1/workouts/active", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "active"
    assert data["name"] == "Morning Session"


def test_no_active_workout_returns_none(client, auth_headers):
    response = client.get("/api/v1/workouts/active", headers=auth_headers)
    assert response.status_code == 200
    assert response.json() is None


def test_add_exercise_to_workout(client, auth_headers, seed_exercise):
    start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    add_resp = client.post(
        f"/api/v1/workouts/{session_id}/exercises",
        json={"exercise_id": str(seed_exercise.id)},
        headers=auth_headers
    )
    assert add_resp.status_code == 201
    assert add_resp.json()["exercise_id"] == str(seed_exercise.id)


def test_add_set_to_exercise(client, auth_headers, seed_exercise):
    start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    add_ex_resp = client.post(
        f"/api/v1/workouts/{session_id}/exercises",
        json={"exercise_id": str(seed_exercise.id)},
        headers=auth_headers
    )
    we_id = add_ex_resp.json()["id"]
    set_resp = client.post(
        f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets",
        json={"set_number": 1, "weight_kg": 100.0, "reps": 5, "is_completed": True},
        headers=auth_headers
    )
    assert set_resp.status_code == 201
    data = set_resp.json()
    assert data["weight_kg"] == 100.0
    assert data["reps"] == 5
    assert data["is_completed"] is True


def test_update_set(client, auth_headers, seed_exercise):
    start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    we_resp = client.post(
        f"/api/v1/workouts/{session_id}/exercises",
        json={"exercise_id": str(seed_exercise.id)},
        headers=auth_headers
    )
    we_id = we_resp.json()["id"]
    set_resp = client.post(
        f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets",
        json={"set_number": 1, "weight_kg": 80.0, "reps": 10, "is_completed": False},
        headers=auth_headers
    )
    set_id = set_resp.json()["id"]
    update_resp = client.put(
        f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets/{set_id}",
        json={"weight_kg": 90.0, "is_completed": True},
        headers=auth_headers
    )
    assert update_resp.status_code == 200
    assert update_resp.json()["weight_kg"] == 90.0
    assert update_resp.json()["is_completed"] is True


def test_finish_workout(client, auth_headers, seed_exercise):
    start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    finish_resp = client.post(f"/api/v1/workouts/{session_id}/finish", headers=auth_headers)
    assert finish_resp.status_code == 200
    data = finish_resp.json()
    assert data["status"] == "completed"
    assert data["finished_at"] is not None


def test_finish_workout_idempotent(client, auth_headers):
    start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    client.post(f"/api/v1/workouts/{session_id}/finish", headers=auth_headers)
    # Second finish should fail (session not active)
    second_resp = client.post(f"/api/v1/workouts/{session_id}/finish", headers=auth_headers)
    assert second_resp.status_code == 400


def test_discard_workout(client, auth_headers):
    start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    discard_resp = client.delete(f"/api/v1/workouts/{session_id}/discard", headers=auth_headers)
    assert discard_resp.status_code == 204
    # Active session should be gone
    active_resp = client.get("/api/v1/workouts/active", headers=auth_headers)
    assert active_resp.json() is None


def test_workout_history(client, auth_headers, seed_exercise):
    # Complete a workout
    start_resp = client.post("/api/v1/workouts/start", json={"name": "Workout 1"}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    we_resp = client.post(
        f"/api/v1/workouts/{session_id}/exercises",
        json={"exercise_id": str(seed_exercise.id)},
        headers=auth_headers
    )
    we_id = we_resp.json()["id"]
    client.post(
        f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets",
        json={"set_number": 1, "weight_kg": 60.0, "reps": 12, "is_completed": True},
        headers=auth_headers
    )
    client.post(f"/api/v1/workouts/{session_id}/finish", headers=auth_headers)

    # Check history
    history_resp = client.get("/api/v1/workouts/history", headers=auth_headers)
    assert history_resp.status_code == 200
    history = history_resp.json()
    assert len(history) == 1
    assert history[0]["name"] == "Workout 1"
    assert history[0]["status"] == "completed"
    assert history[0]["total_sets"] == 1


def test_start_workout_from_routine(client, auth_headers, seed_exercise):
    routine_resp = client.post("/api/v1/routines", json={
        "name": "Push Routine",
        "exercises": [{"exercise_id": str(seed_exercise.id), "planned_sets": 3, "order_index": 0}]
    }, headers=auth_headers)
    routine_id = routine_resp.json()["id"]

    start_resp = client.post("/api/v1/workouts/start", json={
        "source_routine_id": routine_id
    }, headers=auth_headers)
    assert start_resp.status_code == 201
    data = start_resp.json()
    assert data["source_routine_id"] == routine_id
    assert data["routine_name_snapshot"] == "Push Routine"
    # Should have exercises pre-populated
    assert len(data["workout_exercises"]) == 1


def test_data_persists_after_session_lookup(client, auth_headers, seed_exercise):
    """Completed session data can be retrieved by ID after finishing."""
    start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
    session_id = start_resp.json()["id"]
    we_resp = client.post(
        f"/api/v1/workouts/{session_id}/exercises",
        json={"exercise_id": str(seed_exercise.id)},
        headers=auth_headers
    )
    we_id = we_resp.json()["id"]
    client.post(
        f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets",
        json={"set_number": 1, "weight_kg": 100.0, "reps": 5, "is_completed": True},
        headers=auth_headers
    )
    client.post(f"/api/v1/workouts/{session_id}/finish", headers=auth_headers)

    # Retrieve the completed session
    get_resp = client.get(f"/api/v1/workouts/{session_id}", headers=auth_headers)
    assert get_resp.status_code == 200
    data = get_resp.json()
    assert data["status"] == "completed"
    assert len(data["workout_exercises"]) == 1
    sets = data["workout_exercises"][0]["sets"]
    assert len(sets) == 1
    assert sets[0]["weight_kg"] == 100.0


def test_exercise_progress(client, auth_headers, seed_exercise):
    # Complete two workouts
    for weight in [60.0, 70.0]:
        start_resp = client.post("/api/v1/workouts/start", json={}, headers=auth_headers)
        session_id = start_resp.json()["id"]
        we_resp = client.post(
            f"/api/v1/workouts/{session_id}/exercises",
            json={"exercise_id": str(seed_exercise.id)},
            headers=auth_headers
        )
        we_id = we_resp.json()["id"]
        client.post(
            f"/api/v1/workouts/{session_id}/exercises/{we_id}/sets",
            json={"set_number": 1, "weight_kg": weight, "reps": 5, "is_completed": True},
            headers=auth_headers
        )
        client.post(f"/api/v1/workouts/{session_id}/finish", headers=auth_headers)

    progress_resp = client.get(
        f"/api/v1/workouts/progress/exercise/{seed_exercise.id}",
        headers=auth_headers
    )
    assert progress_resp.status_code == 200
    data = progress_resp.json()
    assert data["best_weight_kg"] == 70.0
    assert len(data["history"]) >= 2


def test_dashboard(client, auth_headers):
    response = client.get("/api/v1/workouts/dashboard", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert "total_workouts" in data
    assert "recent_workouts" in data
    assert "weekly_activity" in data
