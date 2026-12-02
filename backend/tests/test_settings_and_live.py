import pytest
from starlette.websockets import WebSocketDisconnect

from conftest import ADMIN, ANALYST, ingest, login


def test_everyone_can_read_the_server_level(client, analyst_h):
    r = client.get("/settings/server-alert-level", headers=analyst_h)
    assert r.status_code == 200 and r.json() == {"level": "High"}


def test_only_an_admin_can_change_it(client, admin_h, analyst_h):
    body = {"level": "Critical"}
    assert client.put("/settings/server-alert-level", json=body, headers=analyst_h).status_code == 403
    assert client.put("/settings/server-alert-level", json=body).status_code == 401

    assert client.put("/settings/server-alert-level", json=body, headers=admin_h).status_code == 200
    assert client.get("/settings/server-alert-level", headers=analyst_h).json()["level"] == "Critical"


def test_only_high_or_critical_are_allowed(client, admin_h):
    r = client.put("/settings/server-alert-level", json={"level": "Low"}, headers=admin_h)
    assert r.status_code == 422


def test_websocket_rejects_a_bad_token(client):
    with pytest.raises(WebSocketDisconnect):
        with client.websocket_connect("/ws/alerts?token=garbage"):
            pass


def test_live_alerts_follow_the_server_level(client, admin_h):
    token = login(client, ANALYST)
    with client.websocket_connect(f"/ws/alerts?token={token}") as ws:
        # level is High: a High alert goes out
        high = ingest(client, {"level": "High"}).json()["incident"]
        assert ws.receive_json()["incident"]["id"] == high["id"]

        # level is Critical: a High alert is stored but NOT pushed ...
        client.put("/settings/server-alert-level", json={"level": "Critical"}, headers=admin_h)
        quiet = ingest(client, {"level": "High"}).json()["incident"]
        # ... and a Critical one is
        loud = ingest(client, {"level": "Critical"}).json()["incident"]
        msg = ws.receive_json()
        assert msg["type"] == "incident"
        assert msg["incident"]["id"] == loud["id"]       # the quiet one never arrived
        assert quiet["id"] != loud["id"]

    # the quiet one is still in the database
    assert client.get(f"/incidents/{quiet['id']}", headers=admin_h).status_code == 200


def test_medium_alerts_are_never_pushed(client, admin_h):
    token = login(client, ADMIN)
    with client.websocket_connect(f"/ws/alerts?token={token}") as ws:
        ingest(client, {"level": "Medium"})
        crit = ingest(client, {"level": "Critical"}).json()["incident"]
        assert ws.receive_json()["incident"]["id"] == crit["id"]
