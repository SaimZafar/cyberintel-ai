"""Send real events from the demo pool to /ingest.

Run with the ROOT .venv (it has pandas and pyarrow):
  python tools/send_events.py --category DoS --n 10
  python tools/send_events.py --n 30 --delay 0.5          (a mix of everything)
"""
import argparse
import json
import time
import urllib.request
from pathlib import Path

import pandas as pd

POOL = Path(__file__).resolve().parents[2] / "ai" / "data" / "processed" / "demo_pool.parquet"
DROP = ["id", "attack_cat", "label", "group"]      # never send the answer to the AI

p = argparse.ArgumentParser()
p.add_argument("--url", default="http://127.0.0.1:9000")
p.add_argument("--key", default="dev-worker-key")
p.add_argument("--category", default="all", help="e.g. DoS, Exploits, Normal, or all")
p.add_argument("--n", type=int, default=10)
p.add_argument("--delay", type=float, default=0.0, help="seconds between events")
p.add_argument("--seed", type=int, default=1)
a = p.parse_args()

pool = pd.read_parquet(POOL)
if a.category != "all":
    pool = pool[pool["attack_cat"] == a.category]
if pool.empty:
    raise SystemExit(f"no events for category {a.category!r}")
sample = pool.sample(min(a.n, len(pool)), random_state=a.seed)

created = 0
for i, (_, row) in enumerate(sample.iterrows(), 1):
    event = json.loads(row.drop(DROP).to_frame().T.to_json(orient="records"))[0]
    body = json.dumps({"source_id": f"host-{i % 20 + 1}", "event": event}).encode()
    req = urllib.request.Request(a.url + "/ingest", data=body, method="POST",
                                 headers={"Content-Type": "application/json",
                                          "X-Worker-Key": a.key})
    try:
        out = json.load(urllib.request.urlopen(req, timeout=30))
    except Exception as e:
        print(f"{i:>3}  true={row['attack_cat']:<14} ERROR {e}")
        continue
    if out["created"]:
        created += 1
        inc = out["incident"]
        print(f"{i:>3}  true={row['attack_cat']:<14} -> INCIDENT #{inc['id']} "
              f"{inc['attack_category']} {inc['severity_level']}")
    else:
        print(f"{i:>3}  true={row['attack_cat']:<14} -> no alert (p_attack {out['p_attack']:.3f})")
    time.sleep(a.delay)
print(f"\n{created} incidents created from {len(sample)} events")