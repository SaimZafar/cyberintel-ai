from conftest import ingest


def seed_incidents(client):
    ingest(client, {"level": "Critical", "category": "Exploits"}, "host-1")
    ingest(client, {"level": "High", "category": "DoS"}, "host-2")
    ingest(client, {"level": "Medium", "category": "Reconnaissance"}, "host-3")


def test_list_filters(client, admin_h):
    seed_incidents(client)

    def count(**params):
        return client.get("/incidents", params=params, headers=admin_h).json()["total"]

    assert count() == 3
    assert count(severity="Critical") == 1
    assert count(severity="critical") == 1          # not case-sensitive
    assert count(category="DoS") == 1
    assert count(severity="All", category="all") == 3
    assert count(status="Resolved") == 0
    assert count(query="host-3") == 1               # search by source
    assert count(query="recon") == 1                # search by category


def test_list_is_paged_and_newest_first(client, admin_h):
    seed_incidents(client)
    page = client.get("/incidents", params={"limit": 2}, headers=admin_h).json()
    assert page["total"] == 3 and len(page["items"]) == 2
    ids = [i["id"] for i in page["items"]]
    assert ids == sorted(ids, reverse=True)
    rest = client.get("/incidents", params={"limit": 2, "offset": 2}, headers=admin_h).json()
    assert len(rest["items"]) == 1


def test_incidents_need_a_login(client):
    assert client.get("/incidents").status_code == 401
    assert client.get("/incidents/1").status_code == 401


def test_detail_and_missing_incident(client, admin_h):
    seed_incidents(client)
    first = client.get("/incidents", headers=admin_h).json()["items"][-1]["id"]
    r = client.get(f"/incidents/{first}", headers=admin_h)
    assert r.status_code == 200
    assert r.json()["notes"] == []
    assert r.json()["explanation_text"] == "test explanation"
    assert client.get("/incidents/9999", headers=admin_h).status_code == 404


def test_status_change(client, analyst_h):
    seed_incidents(client)
    inc_id = client.get("/incidents", headers=analyst_h).json()["items"][0]["id"]

    r = client.patch(f"/incidents/{inc_id}/status", json={"status": "Confirmed"}, headers=analyst_h)
    assert r.status_code == 200 and r.json()["status"] == "Confirmed"

    bad = client.patch(f"/incidents/{inc_id}/status", json={"status": "Banana"}, headers=analyst_h)
    assert bad.status_code == 422


def test_notes(client, analyst_h):
    seed_incidents(client)
    inc_id = client.get("/incidents", headers=analyst_h).json()["items"][0]["id"]

    r = client.post(f"/incidents/{inc_id}/notes", json={"text": "  checked the host  "}, headers=analyst_h)
    assert r.status_code == 201
    assert r.json()["note_text"] == "checked the host"
    assert r.json()["user_name"] == "Alex Mercer"

    detail = client.get(f"/incidents/{inc_id}", headers=analyst_h).json()
    assert len(detail["notes"]) == 1

    assert client.post(f"/incidents/{inc_id}/notes", json={"text": "   "}, headers=analyst_h).status_code == 422
    too_long = {"text": "x" * 2001}
    assert client.post(f"/incidents/{inc_id}/notes", json=too_long, headers=analyst_h).status_code == 422
