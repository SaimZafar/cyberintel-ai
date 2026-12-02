from datetime import datetime
from types import SimpleNamespace

from app.main import _dataset
from conftest import ingest


def row(when, category="DoS", level="High", service="http"):
    return SimpleNamespace(created_at=when, attack_category=category,
                           severity_level=level, service=service)


def labels(data):
    return [p["label"] for p in data["over_time"]]


def test_days_are_ordered_by_date_not_by_text():
    rows = [row(datetime(2026, 12, 1, 9)), row(datetime(2026, 11, 30, 9)), row(datetime(2026, 11, 29, 9))]
    assert labels(_dataset(rows, 7)) == ["29 Nov", "30 Nov", "01 Dec"]


def test_hours_are_ordered_across_midnight():
    rows = [row(datetime(2026, 12, 1, 0, 30)), row(datetime(2026, 11, 30, 23, 30))]
    assert labels(_dataset(rows, 1)) == ["23:00", "00:00"]


def test_hour_labels_follow_the_viewers_clock():
    rows = [row(datetime(2026, 12, 1, 2, 10)), row(datetime(2026, 12, 1, 2, 50))]
    assert labels(_dataset(rows, 1, offset_minutes=0)) == ["02:00"]
    assert labels(_dataset(rows, 1, offset_minutes=300)) == ["07:00"]      # Pakistan, UTC+5
    assert _dataset(rows, 1, offset_minutes=300)["over_time"][0]["count"] == 2


def test_the_day_can_change_with_the_offset():
    rows = [row(datetime(2026, 12, 1, 22, 0))]
    assert labels(_dataset(rows, 7, offset_minutes=0)) == ["01 Dec"]
    assert labels(_dataset(rows, 7, offset_minutes=300)) == ["02 Dec"]


def test_endpoint_accepts_an_offset_and_rejects_nonsense(client, admin_h):
    ingest(client, {"level": "High"})
    ok = client.get("/stats/analytics", params={"tz_offset": 300}, headers=admin_h)
    assert ok.status_code == 200
    assert client.get("/stats/analytics", headers=admin_h).status_code == 200      # offset is optional
    assert client.get("/stats/analytics", params={"tz_offset": 99999}, headers=admin_h).status_code == 422