def test_list_exercises_empty(client, auth_headers):
    response = client.get("/api/v1/exercises", headers=auth_headers)
    assert response.status_code == 200
    assert isinstance(response.json(), list)


def test_create_exercise(client, auth_headers):
    data = {
        "name": "My Custom Curl",
        "muscle_group": "biceps",
        "exercise_type": "dumbbell",
        "equipment": "dumbbells",
    }
    response = client.post("/api/v1/exercises", json=data, headers=auth_headers)
    assert response.status_code == 201
    result = response.json()
    assert result["name"] == "My Custom Curl"
    assert result["is_custom"] is True
    assert "id" in result


def test_get_exercise(client, auth_headers, seed_exercise):
    response = client.get(f"/api/v1/exercises/{seed_exercise.id}", headers=auth_headers)
    assert response.status_code == 200
    assert response.json()["name"] == seed_exercise.name


def test_get_exercise_not_found(client, auth_headers):
    response = client.get("/api/v1/exercises/00000000-0000-0000-0000-000000000000", headers=auth_headers)
    assert response.status_code == 404


def test_update_custom_exercise(client, auth_headers):
    # Create first
    create_resp = client.post("/api/v1/exercises", json={
        "name": "Custom Exercise",
        "muscle_group": "back",
        "exercise_type": "dumbbell",
    }, headers=auth_headers)
    ex_id = create_resp.json()["id"]

    # Update
    update_resp = client.put(f"/api/v1/exercises/{ex_id}", json={
        "name": "Updated Custom Exercise"
    }, headers=auth_headers)
    assert update_resp.status_code == 200
    assert update_resp.json()["name"] == "Updated Custom Exercise"


def test_cannot_edit_builtin_exercise(client, auth_headers, seed_exercise):
    response = client.put(
        f"/api/v1/exercises/{seed_exercise.id}",
        json={"name": "Hacked Name"},
        headers=auth_headers
    )
    assert response.status_code == 403


def test_delete_custom_exercise(client, auth_headers):
    create_resp = client.post("/api/v1/exercises", json={
        "name": "To Delete",
        "muscle_group": "core",
        "exercise_type": "bodyweight",
    }, headers=auth_headers)
    ex_id = create_resp.json()["id"]
    del_resp = client.delete(f"/api/v1/exercises/{ex_id}", headers=auth_headers)
    assert del_resp.status_code == 204


def test_search_exercises(client, auth_headers, seed_exercise):
    response = client.get(f"/api/v1/exercises?search=Bench", headers=auth_headers)
    assert response.status_code == 200
    results = response.json()
    assert any("Bench" in ex["name"] for ex in results)


def test_filter_exercises_by_muscle(client, auth_headers, seed_exercise):
    response = client.get("/api/v1/exercises?muscle_group=chest", headers=auth_headers)
    assert response.status_code == 200
    for ex in response.json():
        assert ex["muscle_group"] == "chest"
