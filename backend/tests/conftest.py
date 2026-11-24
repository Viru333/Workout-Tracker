import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# Use test database — never the dev database
TEST_DATABASE_URL = os.environ.get(
    "TEST_DATABASE_URL",
    "postgresql://gymuser:gympassword@localhost:5432/gymtracker_test"
)

os.environ["DATABASE_URL"] = TEST_DATABASE_URL
os.environ["SECRET_KEY"] = "test-secret-key-not-for-production"
os.environ["INITIAL_ADMIN_EMAIL"] = "testadmin@test.local"
os.environ["INITIAL_ADMIN_PASSWORD"] = "TestPassword1!"
os.environ["INITIAL_ADMIN_NAME"] = "Test Admin"

from app.main import app
from app.db.database import Base, get_db

engine = create_engine(TEST_DATABASE_URL)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def override_get_db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture(scope="session", autouse=True)
def setup_database():
    """Create all tables before tests, drop after."""
    Base.metadata.create_all(bind=engine)
    yield
    Base.metadata.drop_all(bind=engine)


@pytest.fixture(autouse=True)
def reset_db(setup_database):
    """Clear data between tests."""
    yield
    db = TestingSessionLocal()
    try:
        for table in reversed(Base.metadata.sorted_tables):
            db.execute(table.delete())
        db.commit()
    finally:
        db.close()


@pytest.fixture
def db():
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture
def client(db):
    app.dependency_overrides[get_db] = lambda: db
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


@pytest.fixture
def test_user(db):
    from app.repositories.crud import create_user
    return create_user(db, email="user@test.local", name="Test User", password="password123")


@pytest.fixture
def auth_headers(client, test_user):
    response = client.post("/api/v1/auth/login", json={
        "email": "user@test.local",
        "password": "password123"
    })
    assert response.status_code == 200
    token = response.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def seed_exercise(db):
    from app.repositories.crud import create_exercise
    from app.schemas.schemas import ExerciseCreate
    return create_exercise(
        db,
        ExerciseCreate(
            name="Test Bench Press",
            muscle_group="chest",
            exercise_type="barbell",
            equipment="barbell",
        ),
        is_custom=False,
    )
