"""Pretend to be the phone: log in and print live alerts.
Run with the backend .venv (it has websockets):  python tools/listen_alerts.py
"""
import asyncio
import json
import urllib.request

from websockets.asyncio.client import connect

BASE = "http://127.0.0.1:9000"
body = json.dumps({"email": "analyst@cyberintel.test", "password": "password123"}).encode()
req = urllib.request.Request(BASE + "/auth/login", data=body, method="POST",
                             headers={"Content-Type": "application/json"})
token = json.load(urllib.request.urlopen(req))["token"]


async def main():
    async with connect(f"ws://127.0.0.1:9000/ws/alerts?token={token}") as ws:
        print("connected, waiting for alerts (Ctrl+C to stop)")
        async for message in ws:
            inc = json.loads(message)["incident"]
            print(f"ALERT #{inc['id']}  {inc['attack_category']}  {inc['severity_level']}  "
                  f"({inc['severity_score']})  from {inc['source_id']}")

asyncio.run(main())