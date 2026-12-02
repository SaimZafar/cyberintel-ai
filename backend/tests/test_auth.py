from conftest import ADMIN, ANALYST, login


def test_login_returns_token_and_user(client):
    r = client.post("/auth/login", json={"email": ANALYST[0], "password": ANALYST[1]})
    assert r.status_code == 200
    body = r.json()
    assert body["token"]
    assert body["user"]["role"] == "analyst"
    assert "password" not in str(body["user"]).lower()


def test_login_email_is_case_insensitive(client):
    r = client.post("/auth/login", json={"email": "  ADMIN@cyberintel.test ", "password": ADMIN[1]})
    assert r.status_code == 200


def test_wrong_password_is_rejected(client):
    r = client.post("/auth/login", json={"email": ANALYST[0], "password": "wrong"})
    assert r.status_code == 401


def test_unknown_user_is_rejected(client):
    r = client.post("/auth/login", json={"email": "nobody@x.test", "password": "x"})
    assert r.status_code == 401


def test_me_needs_a_token(client):
    assert client.get("/auth/me").status_code == 401
    assert client.get("/auth/me", headers={"Authorization": "Bearer garbage"}).status_code == 401


def test_me_returns_the_signed_in_user(client):
    token = login(client, ADMIN)
    r = client.get("/auth/me", headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 200
    assert r.json()["email"] == ADMIN[0]
