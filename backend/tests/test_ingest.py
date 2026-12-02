from conftest import WORKER_H, ingest


def test_attack_creates_an_incident(client, admin_h):
    r = ingest(client, {"level": "Critical", "category": "Exploits"})
    assert r.status_code == 200
    body = r.json()
    assert body["created"] is True
    assert body["incident"]["severity_level"] == "Critical"
    assert body["incident"]["status"] == "New"
    assert body["incident"]["created_at"].endswith("Z")

    listed = client.get("/incidents", headers=admin_h).json()
    assert listed["total"] == 1


def test_normal_traffic_is_counted_but_not_stored(client, admin_h):
    r = ingest(client, {"normal": True})
    assert r.json()["created"] is False

    assert client.get("/incidents", headers=admin_h).json()["total"] == 0
    assert client.get("/stats/summary", headers=admin_h).json()["events_processed"] == 1


def test_ingest_needs_the_worker_key_or_an_admin(client, admin_h, analyst_h):
    event = {"level": "High"}
    assert ingest(client, event, headers={}).status_code == 401
    assert ingest(client, event, headers={"X-Worker-Key": "wrong"}).status_code == 401
    assert ingest(client, event, headers=WORKER_H).status_code == 200
    assert ingest(client, event, headers=admin_h).status_code == 200
    assert ingest(client, event, headers=analyst_h).status_code == 401   # analysts cannot inject


def test_summary_counts_by_severity(client, admin_h):
    for level in ["Critical", "Critical", "High", "Medium"]:
        ingest(client, {"level": level})
    ingest(client, {"normal": True})

    s = client.get("/stats/summary", headers=admin_h).json()
    assert (s["critical"], s["high"], s["medium"], s["low"]) == (2, 1, 1, 0)
    assert s["events_processed"] == 5


def test_analytics_has_the_three_ranges(client, admin_h):
    ingest(client, {"level": "High", "category": "DoS"})
    data = client.get("/stats/analytics", headers=admin_h).json()
    assert set(data) == {"today", "7d", "30d"}
    assert data["today"]["by_category"] == {"DoS": 1}
    assert data["today"]["by_severity"]["High"] == 1


def test_stats_need_a_login(client):
    assert client.get("/stats/summary").status_code == 401
    assert client.get("/stats/analytics").status_code == 401
