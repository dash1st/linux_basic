"""Arcade hub server: serves the arcade/ folder and keeps game rankings.

Replaces `python -m http.server 8060` for the hub. Static files are served
exactly as before; on top of that there is one small JSON API:

    GET  /api/scores?game=star-runner&player=<id>
         -> {"top": [{"rank", "nick", "best", "stars", "mine"}], "myBest", "myRank"}
    POST /api/scores  {"game", "player", "nick", "score", "stars"}
         -> same shape plus "saved": true when the score became the player's new best.
            A POST with a lower score only renames the player's existing row.

Scores live in arcade/data/scores.json (not committed). Players are anonymous:
each browser makes a random player id and keeps it in localStorage, so the
ranking is for fun among the devices that can reach this server, not anti-cheat.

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
PLAYER_RE = re.compile(r"^[A-Za-z0-9_-]{8,64}$")
TOP_N = 10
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


def board(players, player_id):
    """Builds the public view: top rows without ids, plus this player's own rank."""
    ordered = sorted(players.items(), key=lambda kv: (-kv[1]["best"], kv[1].get("at", 0)))
    top = [
        {"rank": i + 1, "nick": row["nick"], "best": row["best"], "stars": row.get("stars", 0),
         "mine": pid == player_id}
        for i, (pid, row) in enumerate(ordered[:TOP_N])
    ]
    my_rank = next((i + 1 for i, (pid, _) in enumerate(ordered) if pid == player_id), None)
    my_best = players[player_id]["best"] if player_id in players else 0
    return {"top": top, "myBest": my_best, "myRank": my_rank}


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
        player = (q.get("player") or [""])[0]
        if not GAME_RE.match(game):
            return self.send_json(400, {"error": "game 이름이 올바르지 않아요"})
        with _lock:
            players = load_scores().get(game, {})
        return self.send_json(200, board(players, player if PLAYER_RE.match(player) else None))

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
            game, player = str(body["game"]), str(body["player"])
            score, stars = int(body.get("score", 0)), int(body.get("stars", 0))
        except (ValueError, KeyError, TypeError):
            return self.send_json(400, {"error": "요청 내용이 올바르지 않아요"})
        if not GAME_RE.match(game) or not PLAYER_RE.match(player) or not 0 <= score <= MAX_SCORE:
            return self.send_json(400, {"error": "요청 내용이 올바르지 않아요"})
        nick = clean_nick(body.get("nick"))
        saved = changed = False
        with _lock:
            data = load_scores()
            players = data.setdefault(game, {})
            row = players.get(player)
            if row is None and score > 0 and len(players) >= MAX_PLAYERS_PER_GAME:
                return self.send_json(507, {"error": "랭킹이 가득 찼어요"})
            if score > (row["best"] if row else 0):
                players[player] = {"nick": nick, "best": score, "stars": max(0, stars), "at": int(time.time())}
                saved = changed = True
            elif row is not None and row["nick"] != nick:
                row["nick"] = nick
                changed = True
            if changed:
                save_scores(data)
            result = board(players, player)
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
