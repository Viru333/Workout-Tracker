def test_create_routine(client, auth_headers, seed_exercise):
    data = {
        "name": "Push Day",
        "description": "Chest, shoulders, triceps",
        "exercises": [
            {
                "exercise_id": str(seed_exercise.id),
                "planned_sets": 4,
                "target_reps": 8,
                "order_index": 0,
            }
        ]
    }
    response = client.post("/api/v1/routines", json=data, headers=auth_headers)
    assert response.status_code == 201
    result = response.json()
    assert result["name"] == "Push Day"
    assert len(result["routine_exercises"]) == 1


def test_list_routines(client, auth_headers):
    client.post("/api/v1/routines", json={"name": "Routine A"}, headers=auth_headers)
    response = client.get("/api/v1/routines", headers=auth_headers)
    assert response.status_code == 200
    assert len(response.json()) >= 1


def test_get_routine(client, auth_headers):
    create_resp = client.post("/api/v1/routines", json={"name": "My Routine"}, headers=auth_headers)
    routine_id = create_resp.json()["id"]
    response = client.get(f"/api/v1/routines/{routine_id}", headers=auth_headers)
    assert response.status_code == 200
    assert response.json()["name"] == "My Routine"


def test_update_routine(client, auth_headers):
    create_resp = client.post("/api/v1/routines", json={"name": "Old Name"}, headers=auth_headers)
    routine_id = create_resp.json()["id"]
    update_resp = client.put(f"/api/v1/routines/{routine_id}", json={"name": "New Name"}, headers=auth_headers)
    assert update_resp.status_code == 200
    assert update_resp.json()["name"] == "New Name"


def test_delete_routine(client, auth_headers):
    create_resp = client.post("/api/v1/routines", json={"name": "To Delete"}, headers=auth_headers)
    routine_id = create_resp.json()["id"]
    del_resp = client.delete(f"/api/v1/routines/{routine_id}", headers=auth_headers)
    assert del_resp.status_code == 204
    # Verify gone
    get_resp = client.get(f"/api/v1/routines/{routine_id}", headers=auth_headers)
    assert get_resp.status_code == 404


def test_add_exercise_to_routine(client, auth_headers, seed_exercise):
    create_resp = client.post("/api/v1/routines", json={"name": "Leg Day"}, headers=auth_headers)
    routine_id = create_resp.json()["id"]
    add_resp = client.post(
        f"/api/v1/routines/{routine_id}/exercises",
        json={"exercise_id": str(seed_exercise.id), "planned_sets": 3, "order_index": 0},
        headers=auth_headers
    )
    assert add_resp.status_code == 201
    assert add_resp.json()["exercise"]["id"] == str(seed_exercise.id)


def test_remove_exercise_from_routine(client, auth_headers, seed_exercise):
    create_resp = client.post("/api/v1/routines", json={"name": "Back Day"}, headers=auth_headers)
    routine_id = create_resp.json()["id"]
    add_resp = client.post(
        f"/api/v1/routines/{routine_id}/exercises",
        json={"exercise_id": str(seed_exercise.id), "planned_sets": 3, "order_index": 0},
        headers=auth_headers
    )
    re_id = add_resp.json()["id"]
    del_resp = client.delete(f"/api/v1/routines/{routine_id}/exercises/{re_id}", headers=auth_headers)
    assert del_resp.status_code == 204
