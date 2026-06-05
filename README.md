<p align="center">
  <img src="assets/hero.png" alt="Bella — your personal Mac assistant" width="820">
</p>

<h1 align="center">🛎️ Bella</h1>
<p align="center"><b>A Jarvis for your Mac.</b> She starts with one job: <i>never let you miss a meeting again.</i></p>

---

## The story

I missed a meeting because I had **100 tabs open**.

The invite was sitting in Google Calendar. The reminder fired *somewhere* behind a wall of tabs, Slack threads, and three Figma windows — and I never saw it. By the time someone pinged "you joining?", it was 12 minutes in.

Turns out the real problem was worse than tabs: **my work calendar was never even synced to my Mac.** The reminders had nowhere to show up.

So I built **Bella**. She lives on the laptop, reads my calendar natively, and **fires a loud, impossible-to-ignore notification 10 minutes before every meeting** — banner *and* a chime — even when Claude, my editor, and all 100 tabs are closed. She runs in the background, on login, after reboots. Set once, forget forever.

This is Bella's first skill. More are coming.

<p align="center">
  <img src="assets/notification.svg" alt="Example Bella notification" width="620">
</p>

---

## Quick start

```bash
git clone https://github.com/manvendrakumar-hub/Bella.git
cd Bella
```

Then **double-click `setup.command`** in Finder (or run `./setup.command`). It will:

1. Compile Bella's native reader and register the background agent
2. Open **Internet Accounts** so you can sync your Google work calendar
3. Trigger the **Calendar permission** popup (click *Allow*)
4. Fire a **test notification** so you know she's alive

That's it. Bella is now watching every 60 seconds. 🎉

> Requires macOS + Xcode Command Line Tools (`xcode-select --install`). No Homebrew, no API keys, no cloud.

---

## How she works

<p align="center">
  <img src="assets/architecture.svg" alt="Bella architecture" width="960">
</p>

Everything is **local and native** — your calendar data never leaves the Mac.

| Piece | What it does |
|-------|--------------|
| [`src/bella_reader.swift`](src/bella_reader.swift) | A tiny native **EventKit** binary. Lists meetings starting in the next 15 min. Skips all-day events and any meeting you've **declined**. |
| [`src/bella_reminder.py`](src/bella_reminder.py) | The brain. When a meeting is ≤ 10 min away and hasn't been announced, it fires a banner + chime and records it so you're **never double-pinged**. |
| [`launchagent/com.bella.meeting-reminder.plist`](launchagent/com.bella.meeting-reminder.plist) | The macOS **launchd** agent — runs the check every 60s, on login, after reboots. |
| [`setup.command`](setup.command) / [`install.sh`](install.sh) | One-click install + a guided walkthrough of the two manual steps. |

> **Why deploy outside the project folder?** macOS privacy (TCC) blocks background
> agents from reading `~/Desktop` and `~/Documents`. So the *running* agent is
> deployed to `~/Library/Application Support/Bella`. This repo is the editable
> source — re-run `setup.command` to push edits to the live agent.

---

## Two things only you can do

These can't be scripted (Apple guards them on purpose):

1. **Sync your work calendar** — System Settings → *Internet Accounts* → add your Google work account → enable **Calendars**.
2. **Allow Calendar access** — when the popup appears during setup, click **Allow** (or enable `bella-reader` under System Settings → Privacy & Security → Calendars).

---

## Tuning

Edit the constants at the top of [`src/bella_reminder.py`](src/bella_reminder.py), then re-run `setup.command`:

| Setting | Default | Meaning |
|---------|---------|---------|
| `LEAD_MIN` | `10` | Minutes before a meeting to notify |
| `WINDOW_MIN` | `15` | How far ahead the reader looks |
| `SOUND` | `Glass` | The chime |

## Manage

```bash
RT="$HOME/Library/Application Support/Bella"

tail -f "$RT/logs/bella.log"                          # watch her work
launchctl bootout "gui/$(id -u)/com.bella.meeting-reminder"   # pause
./setup.command                                       # resume / reinstall
```

## Troubleshooting

- **No notifications?** Check `~/Library/Application Support/Bella/logs/bella.log`. If it says *Calendar access not granted*, open Terminal and run `"$HOME/Library/Application Support/Bella/bin/bella-reader" 60` once, then click **OK**.
- **Silent notifications?** Allow notifications for *Script Editor* in System Settings → Notifications. (The `afplay` chime sounds regardless.)
- **Work meetings missing?** Confirm step 1 — the Google account's *Calendars* toggle must be on.

---

## Roadmap

Bella is just getting started. Planned skills:

- [x] **Meeting reminders** — 10-min heads-up before every meeting
- [ ] Aggressive mode — a modal you *must* dismiss for can't-miss meetings
- [ ] Auto-join the video link from the notification
- [ ] Daily morning brief of the day's calendar
- [ ] More Jarvis things ✨

---

<p align="center"><sub>Built as a personal assistant project. Runs entirely on your Mac.</sub></p>
