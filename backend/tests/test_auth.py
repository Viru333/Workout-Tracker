def test_health_check(client):
    response = client.get("/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "healthy"
    assert data["database"] == "connected"


def test_login_success(client, test_user):
    response = client.post("/api/v1/auth/login", json={
        "email": "user@test.local",
        "password": "password123"
    })
    assert response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert data["token_type"] == "bearer"


def test_login_wrong_password(client, test_user):
    response = client.post("/api/v1/auth/login", json={
        "email": "user@test.local",
        "password": "wrongpassword"
    })
    assert response.status_code == 401


def test_login_nonexistent_user(client):
    response = client.post("/api/v1/auth/login", json={
        "email": "nobody@test.local",
        "password": "password123"
    })
    assert response.status_code == 401


def test_get_me(client, auth_headers):
    response = client.get("/api/v1/auth/me", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["email"] == "user@test.local"
    assert "hashed_password" not in data
    assert "password" not in data


def test_unauthorized_without_token(client):
    response = client.get("/api/v1/auth/me")
    assert response.status_code == 401
