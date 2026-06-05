#!/bin/bash
# Bella — meeting reminder installer.
#
# The editable project can live anywhere (e.g. your Desktop). But macOS TCC
# blocks launchd agents from reading ~/Desktop, ~/Documents, etc., so the
# RUNNING agent is deployed to ~/Library/Application Support/Bella, which is the
# standard, unprotected location for installed background tools.
#
# Safe to re-run any time — it redeploys cleanly. Re-run after editing the
# Python or Swift to push your changes to the live agent.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME="$HOME/Library/Application Support/Bella"
LABEL="com.bella.meeting-reminder"
AGENT_DST="$HOME/Library/LaunchAgents/${LABEL}.plist"
UID_NUM="$(id -u)"

echo "Project:  $SRC_DIR"
echo "Runtime:  $RUNTIME"
mkdir -p "$RUNTIME/bin" "$RUNTIME/state" "$RUNTIME/logs" "$HOME/Library/LaunchAgents"

echo "→ Compiling native EventKit reader…"
xcrun swiftc -O \
    -framework EventKit -framework Foundation \
    "$SRC_DIR/src/bella_reader.swift" \
    -o "$RUNTIME/bin/bella-reader"

echo "→ Deploying reminder script…"
cp "$SRC_DIR/src/bella_reminder.py" "$RUNTIME/bella_reminder.py"

echo "→ Installing background agent…"
sed "s|__BELLA_DIR__|$RUNTIME|g" \
    "$SRC_DIR/launchagent/${LABEL}.plist" > "$AGENT_DST"

launchctl bootout "gui/$UID_NUM/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$UID_NUM" "$AGENT_DST"
launchctl enable "gui/$UID_NUM/$LABEL" 2>/dev/null || true

echo "→ Requesting Calendar access (approve the popup if it appears)…"
launchctl kickstart -k "gui/$UID_NUM/$LABEL" 2>/dev/null || true
"$RUNTIME/bin/bella-reader" 15 >/dev/null 2>&1 || true

echo ""
echo "✅ Bella installed and running (checks every 60s)."
echo "   Logs:  $RUNTIME/logs/bella.log"
echo "   Test:  python3 \"$SRC_DIR/src/bella_reminder.py\" --test"
echo ""
echo "If you have NOT yet added your work calendar to this Mac:"
echo "   System Settings → Internet Accounts → Add Google → sign in →"
echo "   enable Calendars. Then meetings will start showing up."
