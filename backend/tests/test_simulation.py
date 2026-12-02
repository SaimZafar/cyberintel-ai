import time

from fastapi import HTTPException

from app import main, simulation


def fake_pool(monkeypatch):
    """Two tiny categories, so the tests never need the real dataset."""
    monkeypatch.setattr(simulation, "_pool_cache", {
        "DoS": [{"level": "High", "category": "DoS"}, {"level": "Critical", "category": "DoS"}],
        "Normal": [{"normal": True}],
    })


def wait_until_done(client, headers, seconds=10):
    deadline = time.time() + seconds
    while time.time() < deadline:
        st = client.get("/simulation/status", headers=headers).json()
        if st["state"] != "running":
            return st
        time.sleep(0.05)
    raise AssertionError("the replay did not finish in time")


def start(client, headers, **body):
    payload = {"scenario": "DoS", "intensity": "High", "total": 6, **body}
    return client.post("/simulation/start", json=payload, headers=headers)


def test_only_an_admin_can_use_the_lab(client, analyst_h):
    assert client.get("/simulation/status", headers=analyst_h).status_code == 403
    assert client.post("/simulation/start", json={}, headers=analyst_h).status_code == 403
    assert client.post("/simulation/stop", headers=analyst_h).status_code == 403
    assert client.get("/simulation/status").status_code == 401


def test_status_is_idle_at_first(client, admin_h):
    st = client.get("/simulation/status", headers=admin_h).json()
    assert st["state"] == "idle" and st["events_sent"] == 0


def test_a_replay_runs_to_the_end(client, admin_h, monkeypatch):
    fake_pool(monkeypatch)
    r = start(client, admin_h, total=6)
    assert r.status_code == 200 and r.json()["state"] == "running"

    st = wait_until_done(client, admin_h)
    assert st["state"] == "stopped"
    assert st["events_sent"] == 6 and st["events_total"] == 6
    assert st["incidents_created"] == 6
    assert st["error"] is None

    assert client.get("/incidents", headers=admin_h).json()["total"] == 6
    assert client.get("/stats/summary", headers=admin_h).json()["events_processed"] == 6


def test_normal_traffic_counts_events_but_makes_no_incidents(client, admin_h, monkeypatch):
    fake_pool(monkeypatch)
    start(client, admin_h, scenario="Normal", total=4)
    st = wait_until_done(client, admin_h)
    assert st["events_sent"] == 4 and st["incidents_created"] == 0
    assert client.get("/stats/summary", headers=admin_h).json()["events_processed"] == 4


def test_bad_requests_are_refused(client, admin_h, monkeypatch):
    fake_pool(monkeypatch)
    assert start(client, admin_h, scenario="Nope").status_code == 422
    assert start(client, admin_h, intensity="Fast").status_code == 422
    assert start(client, admin_h, total=0).status_code == 422
    assert start(client, admin_h, total=5000).status_code == 422


def test_only_one_replay_at_a_time(client, admin_h, monkeypatch):
    fake_pool(monkeypatch)
    assert start(client, admin_h, intensity="Low", total=50).status_code == 200
    assert start(client, admin_h).status_code == 409
    client.post("/simulation/stop", headers=admin_h)


def test_stop_ends_a_replay_early(client, admin_h, monkeypatch):
    fake_pool(monkeypatch)
    start(client, admin_h, intensity="Low", total=100)        # would take 50 s
    time.sleep(0.2)
    r = client.post("/simulation/stop", headers=admin_h)
    assert r.json()["state"] == "stopped"

    sent = client.get("/simulation/status", headers=admin_h).json()["events_sent"]
    time.sleep(0.8)
    assert client.get("/simulation/status", headers=admin_h).json()["events_sent"] == sent
    assert sent < 100

    assert start(client, admin_h, total=2).status_code == 200   # a new run is allowed afterwards


def test_stop_when_nothing_runs_is_harmless(client, admin_h):
    r = client.post("/simulation/stop", headers=admin_h)
    assert r.status_code == 200 and r.json()["state"] == "idle"


def test_the_run_stops_when_the_ai_service_is_down(client, admin_h, monkeypatch):
    fake_pool(monkeypatch)

    async def down(event):
        raise HTTPException(503, "AI service is not reachable")

    monkeypatch.setattr(main, "call_detector", down)
    start(client, admin_h, total=50)
    st = wait_until_done(client, admin_h)
    assert st["state"] == "stopped"
    assert st["events_sent"] == 0
    assert "not reachable" in st["error"]
