"""Arcade hub server: serves the arcade/ folder and keeps game rankings.

Replaces `python -m http.server 8060` for the hub. Static files are served
exactly as before; on top of that there is one small JSON API:

    GET  /api/scores?game=star-runner&nick=<name>&limit=<1..100>
         -> {"top": [{"rank", "nick", "best", "stars", "mine"}], "myBest", "myRank", "total"}
    POST /api/scores  {"game", "nick", "score", "stars"}
         -> same shape plus "saved": true when the score became that name's new best.

One row per nickname (case and spacing ignored): the same name on a phone and
on the desktop adds to one row, a different name makes a new row. Old rows keyed
by a browser id are folded into their nickname on read. Scores live in
arcade/data/scores.json (not committed); this is for fun among the devices that
can reach this server, not anti-cheat.

Run:  python arcade/server.py [--port 8060] [--bind 0.0.0.0]
"""
import argparse
import json
import os
import re
import tempfile
import threading
import time
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

ARCADE_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_FILE = os.path.join(ARCADE_DIR, "data", "scores.json")

GAME_RE = re.compile(r"^[a-z0-9-]{1,40}$")
TOP_N = 10
TOP_MAX = 100
MAX_PLAYERS_PER_GAME = 5000
MAX_SCORE = 10_000_000
MAX_BODY = 2048

_lock = threading.Lock()


def load_scores():
    """Reads the score file; a missing or broken file counts as empty."""
    try:
        with open(DATA_FILE, encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def save_scores(data):
    """Writes the score file atomically so a crash never leaves half a file."""
    os.makedirs(os.path.dirname(DATA_FILE), exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(DATA_FILE), suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    os.replace(tmp, DATA_FILE)


def clean_nick(value):
    """Collapses whitespace, drops control characters, keeps at most 12 characters."""
    text = "".join(ch for ch in str(value or "") if ch.isprintable())
    return " ".join(text.split())[:12] or "이름 없음"


def nick_key(nick):
    """The row key for a nickname: case and spacing do not make a new row."""
    return clean_nick(nick).casefold().replace(" ", "")


def by_nick(players):
    """Folds old rows keyed by browser id into one row per nickname (best score wins)."""
    rows = {}
    for row in players.values():
        if not isinstance(row, dict) or "best" not in row:
            continue
        key = nick_key(row.get("nick"))
        if key not in rows or row["best"] > rows[key]["best"]:
            rows[key] = row
    return rows


def board(players, my_key, limit=TOP_N):
    """Builds the public view: the top rows, plus the rank of the asked-for nickname."""
    ordered = sorted(players.items(), key=lambda kv: (-kv[1]["best"], kv[1].get("at", 0)))
    top = [
        {"rank": i + 1, "nick": row["nick"], "best": row["best"], "stars": row.get("stars", 0),
         "mine": key == my_key}
        for i, (key, row) in enumerate(ordered[:limit])
    ]
    my_rank = next((i + 1 for i, (key, _) in enumerate(ordered) if key == my_key), None)
    my_best = players[my_key]["best"] if my_key in players else 0
    return {"top": top, "myBest": my_best, "myRank": my_rank, "total": len(ordered)}


class ArcadeHandler(SimpleHTTPRequestHandler):
    """Static files from arcade/, plus /api/scores."""

    def send_json(self, status, payload):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        url = urlparse(self.path)
        if url.path != "/api/scores":
            return super().do_GET()
        q = parse_qs(url.query)
        game = (q.get("game") or [""])[0]
        nick = (q.get("nick") or [""])[0]
        try:
            limit = min(TOP_MAX, max(1, int((q.get("limit") or [TOP_N])[0])))
        except ValueError:
            limit = TOP_N
        if not GAME_RE.match(game):
            return self.send_json(400, {"error": "game 이름이 올바르지 않아요"})
        with _lock:
            players = by_nick(load_scores().get(game, {}))
        return self.send_json(200, board(players, nick_key(nick) if nick.strip() else None, limit))

    def do_POST(self):
        if urlparse(self.path).path != "/api/scores":
            return self.send_json(404, {"error": "없는 주소예요"})
        try:
            length = int(self.headers.get("Content-Length") or 0)
        except ValueError:
            length = 0
        if length <= 0 or length > MAX_BODY:
            return self.send_json(400, {"error": "요청 크기가 올바르지 않아요"})
        try:
            body = json.loads(self.rfile.read(length).decode("utf-8"))
            game = str(body["game"])
            score, stars = int(body.get("score", 0)), int(body.get("stars", 0))
        except (ValueError, KeyError, TypeError, AttributeError):
            return self.send_json(400, {"error": "요청 내용이 올바르지 않아요"})
        if not GAME_RE.match(game) or not 0 <= score <= MAX_SCORE:
            return self.send_json(400, {"error": "요청 내용이 올바르지 않아요"})
        nick = clean_nick(body.get("nick"))
        key = nick_key(nick)
        saved = False
        with _lock:
            data = load_scores()
            old = data.get(game, {})
            players = by_nick(old)
            row = players.get(key)
            if row is None and score > 0 and len(players) >= MAX_PLAYERS_PER_GAME:
                return self.send_json(507, {"error": "랭킹이 가득 찼어요"})
            if score > (row["best"] if row else 0):
                players[key] = {"nick": nick, "best": score, "stars": max(0, stars), "at": int(time.time())}
                saved = True
            if saved or players != old:
                data[game] = players
                save_scores(data)
            result = board(players, key)
        result["saved"] = saved
        return self.send_json(200, result)

    def log_message(self, fmt, *args):
        if "/api/" in (args[0] if args else ""):
            return  # keep the console quiet about score polling
        super().log_message(fmt, *args)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--port", type=int, default=8060)
    parser.add_argument("--bind", default="0.0.0.0")
    args = parser.parse_args()
    handler = partial(ArcadeHandler, directory=ARCADE_DIR)
    server = ThreadingHTTPServer((args.bind, args.port), handler)
    print(f"arcade: http://localhost:{args.port}/  (scores: {DATA_FILE})")
    server.serve_forever()


if __name__ == "__main__":
    main()
