"""Simulation Lab: replays recorded events from the demo pool through the same
path as /ingest, at a chosen speed. It runs inside the server process, so only
one server worker should be used (the default for uvicorn)."""
import asyncio
import json
import random
import time
from pathlib import Path

POOL = Path(__file__).resolve().parents[2] / "ai" / "data" / "processed" / "demo_pool.parquet"
DROP = ["id", "attack_cat", "label", "group"]     # never send the answer to the AI
RATES = {"Low": 2, "Medium": 5, "High": 10}       # events per second
MAX_FAILS = 5                                     # stop after this many failures in a row

_pool_cache = None


class SimulationError(Exception):
    def __init__(self, message: str, status: int = 400):
        super().__init__(message)
        self.status = status


def _load_pool() -> dict:
    """{category: [event, ...]}, loaded once. The answer columns are removed."""
    global _pool_cache
    if _pool_cache is not None:
        return _pool_cache
    try:
        import pandas as pd
        if not POOL.exists():
            raise SimulationError(f"Demo pool not found: {POOL}", 500)
        df = pd.read_parquet(POOL)
    except ImportError:
        raise SimulationError("pandas and pyarrow must be installed to run a replay", 500)
    pool = {}
    for cat, part in df.groupby("attack_cat"):
        part = part.drop(columns=DROP, errors="ignore")
        pool[str(cat)] = json.loads(part.to_json(orient="records"))
    _pool_cache = pool
    return pool


class Simulation:
    def __init__(self):
        self.state = "idle"            # idle | running | stopped
        self.scenario = "DoS"
        self.intensity = "Medium"
        self.events_sent = 0
        self.events_total = 0
        self.incidents = 0
        self.error = None
        self._task = None

    def status(self) -> dict:
        return {
            "state": self.state,
            "scenario": self.scenario,
            "intensity": self.intensity,
            "events_sent": self.events_sent,
            "events_total": self.events_total,
            "incidents_created": self.incidents,
            "error": self.error,
        }

    def start(self, scenario: str, intensity: str, total: int, send) -> dict:
        """send(source_id, event) -> bool says whether an incident was created."""
        if self.state == "running":
            raise SimulationError("A replay is already running", 409)
        if intensity not in RATES:
            raise SimulationError(f"intensity must be one of {list(RATES)}", 422)
        pool = _load_pool()
        if scenario not in pool:
            raise SimulationError(f"scenario must be one of {sorted(pool)}", 422)

        events = list(pool[scenario])
        random.shuffle(events)
        self.state = "running"
        self.scenario = scenario
        self.intensity = intensity
        self.events_sent = 0
        self.events_total = total
        self.incidents = 0
        self.error = None
        self._task = asyncio.create_task(self._run(events, RATES[intensity], send))
        return self.status()

    def stop(self) -> dict:
        if self._task is not None and not self._task.done():
            self._task.cancel()
        if self.state == "running":
            self.state = "stopped"
        return self.status()

    async def _run(self, events: list, rate: int, send):
        interval = 1.0 / rate
        fails = 0
        try:
            for i in range(self.events_total):
                began = time.monotonic()
                try:
                    created = await send(f"host-{i % 20 + 1}", events[i % len(events)])
                    fails = 0
                    self.events_sent += 1
                    if created:
                        self.incidents += 1
                except Exception as e:
                    fails += 1
                    if fails >= MAX_FAILS:
                        self.error = f"Stopped: {getattr(e, 'detail', None) or e}"
                        break
                await asyncio.sleep(max(0.0, interval - (time.monotonic() - began)))
        except asyncio.CancelledError:
            pass                      # stop() already set the state
        finally:
            if self.state == "running":
                self.state = "stopped"