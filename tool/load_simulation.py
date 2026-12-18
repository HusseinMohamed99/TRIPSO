#!/usr/bin/env python3
"""Local load simulation for public read paths (mock/static).

Serves the bundled catalogue snapshot over localhost HTTP and fires
concurrent requests, modelling the static-catalogue distribution path.
This does NOT measure Firestore, Firebase quotas, or real devices;
it only shows the static file path scales trivially compared with
per-open document reads. Honest limits are printed with results.
"""
import concurrent.futures
import http.server
import json
import threading
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SNAPSHOT = ROOT / "assets" / "catalogue" / "cities_snapshot.json"


def main() -> None:
    payload = SNAPSHOT.read_bytes()
    print(f"snapshot bytes: {len(payload)}")

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)

        def log_message(self, *args):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{port}/cities_snapshot.json"

    for concurrency, total in [(10, 100), (25, 250)]:
        start = time.perf_counter()
        errors = 0

        def fetch(_):
            with urllib.request.urlopen(url, timeout=10) as response:
                return len(response.read())

        with concurrent.futures.ThreadPoolExecutor(concurrency) as pool:
            for result in pool.map(fetch, range(total)):
                if result != len(payload):
                    errors += 1
        elapsed = time.perf_counter() - start
        print(
            f"concurrency={concurrency} requests={total} "
            f"elapsed={elapsed:.2f}s rps={total / elapsed:.0f} errors={errors}"
        )
    server.shutdown()
    data = json.loads(payload)
    print(f"snapshot version={data['version']} cities={len(data['cities'])}")
    print("LIMITS: localhost static file only; no Firestore, no network,")
    print("no device. Firestore free tier remains the real ceiling until")
    print("the full catalogue is published as a static file (docs/SCALE.md).")


if __name__ == "__main__":
    main()
