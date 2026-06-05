#!/usr/bin/env python3
"""Bella meeting reminder.

Runs every minute via launchd. Asks the native EventKit reader for upcoming
meetings, and fires a loud macOS notification exactly once per meeting when it
is <= LEAD_MIN minutes away. State is persisted so a meeting is never announced
twice.

Manual use:
    python3 bella_reminder.py          # one real check
    python3 bella_reminder.py --test   # fire a sample notification right now
"""

import datetime
import json
import os
import pathlib
import subprocess
import sys

# ---- config ---------------------------------------------------------------
LEAD_MIN = 10          # notify this many minutes before a meeting starts
WINDOW_MIN = 15        # how far ahead the reader looks
SOUND = "/System/Library/Sounds/Glass.aiff"
PRUNE_AFTER_MIN = 180  # drop state entries older than this

# When deployed, this file lives at <runtime>/bella_reminder.py with the reader
# at <runtime>/bin/bella-reader, so BASE is simply this file's directory.
BASE = pathlib.Path(__file__).resolve().parent
READER = BASE / "bin" / "bella-reader"
STATE = BASE / "state" / "notified.json"


# ---- helpers --------------------------------------------------------------
def log(msg: str) -> None:
    ts = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{ts}] {msg}", flush=True)


def load_state() -> dict:
    try:
        return json.loads(STATE.read_text())
    except Exception:
        return {}


def save_state(state: dict) -> None:
    STATE.parent.mkdir(parents=True, exist_ok=True)
    STATE.write_text(json.dumps(state))


def notify(title: str, subtitle: str, body: str) -> None:
    """Banner notification + an audible chime so it is hard to miss."""
    # ensure_ascii=False: AppleScript has no \uXXXX escape, so emit literal
    # UTF-8 (·, —, etc.). json still escapes quotes/backslashes correctly.
    def q(s):
        return json.dumps(s, ensure_ascii=False)

    script = (
        f"display notification {q(body)} "
        f"with title {q(title)} "
        f"subtitle {q(subtitle)} "
        f'sound name "Glass"'
    )
    subprocess.run(["osascript", "-e", script], check=False)
    # Belt-and-suspenders: play the sound directly too (notification audio can
    # be muted per-app, but afplay always works).
    if os.path.exists(SOUND):
        subprocess.run(["afplay", SOUND], check=False)


def read_events() -> list:
    if not READER.exists():
        log(f"reader missing at {READER} — run install.sh")
        return []
    res = subprocess.run(
        [str(READER), str(WINDOW_MIN)],
        capture_output=True, text=True, check=False,
    )
    if res.returncode == 2:
        log("Calendar access NOT granted. Approve bella-reader in "
            "System Settings > Privacy & Security > Calendars.")
        return []
    if res.stderr.strip():
        log(f"reader stderr: {res.stderr.strip()}")
    try:
        return json.loads(res.stdout or "[]")
    except json.JSONDecodeError:
        log(f"could not parse reader output: {res.stdout[:200]!r}")
        return []


def parse_iso(s: str) -> datetime.datetime:
    # Python 3.9's fromisoformat does not accept a trailing 'Z'.
    return datetime.datetime.fromisoformat(s.replace("Z", "+00:00"))


# ---- main -----------------------------------------------------------------
def run_once() -> None:
    now = datetime.datetime.now(datetime.timezone.utc)
    events = read_events()
    state = load_state()
    changed = False

    for ev in events:
        try:
            start = parse_iso(ev["start"])
        except Exception:
            continue
        mins = (start - now).total_seconds() / 60.0
        key = f'{ev.get("id")}|{ev.get("start")}'

        if 0 < mins <= LEAD_MIN and key not in state:
            local = start.astimezone()
            when = local.strftime("%-I:%M %p")
            extra = ev.get("location") or ev.get("url") or ""
            body = f"Starts at {when}" + (f"  ·  {extra}" if extra else "")
            notify(
                title=f"Bella · Meeting in {round(mins)} min",
                subtitle=ev.get("title", "(no title)"),
                body=body,
            )
            log(f"notified: {ev.get('title')} @ {when} (in {round(mins)} min)")
            state[key] = now.isoformat()
            changed = True

    # prune old entries
    cutoff = now - datetime.timedelta(minutes=PRUNE_AFTER_MIN)
    for k in list(state.keys()):
        try:
            if parse_iso(state[k]) < cutoff:
                del state[k]
                changed = True
        except Exception:
            del state[k]
            changed = True

    if changed:
        save_state(state)


def run_test() -> None:
    now = datetime.datetime.now().astimezone()
    soon = (now + datetime.timedelta(minutes=10)).strftime("%-I:%M %p")
    notify(
        title="Bella · Meeting in 10 min",
        subtitle="Test meeting — Bella is working",
        body=f"Starts at {soon}  ·  This is a test notification",
    )
    log("fired test notification")


if __name__ == "__main__":
    if "--test" in sys.argv:
        run_test()
    else:
        run_once()
