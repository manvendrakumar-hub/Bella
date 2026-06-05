#!/bin/bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║  Bella — one-click setup                                           ║
# ║  Double-click this file (Finder) on any Mac to install Bella and   ║
# ║  walk through the two manual steps. Safe to run again any time.    ║
# ╚══════════════════════════════════════════════════════════════════╝
set -uo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME="$HOME/Library/Application Support/Bella"
LABEL="com.bella.meeting-reminder"
cd "$SRC_DIR"

bold(){ printf "\033[1m%s\033[0m\n" "$1"; }
ok(){ printf "  \033[32m✓\033[0m %s\n" "$1"; }
step(){ printf "\n\033[1;36m▶ %s\033[0m\n" "$1"; }
pause(){ printf "\n   Press \033[1mReturn\033[0m to continue… "; read -r _; }

clear
bold "🛎️  Welcome to Bella — your meeting reminder"
echo "    Bella fires a loud notification 10 minutes before every meeting."
echo "    This will install her and survive reboots. Let's go."

# ── 0. sanity checks ────────────────────────────────────────────────
step "Checking prerequisites"
if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "  ✗ Swift compiler not found."
  echo "    Install Xcode Command Line Tools, then run me again:"
  echo "        xcode-select --install"
  pause; exit 1
fi
ok "Swift compiler found"
command -v python3 >/dev/null 2>&1 && ok "python3 found" || { echo "  ✗ python3 missing"; exit 1; }

# ── 1. build + install the background agent ─────────────────────────
step "Installing Bella (compiling reader + registering background agent)"
bash "$SRC_DIR/install.sh"

# ── 2. add your work calendar to this Mac ───────────────────────────
step "Add your work calendar to this Mac (one time)"
echo "    Your meetings live in Google Calendar — this Mac needs to sync them."
echo "    I'll open Internet Accounts. Add your Google account and turn ON"
echo "    'Calendars'. (Skip if it's already added.)"
pause
open "x-apple.systempreferences:com.apple.Internet-Accounts-Settings.extension" 2>/dev/null \
  || open "/System/Library/PreferencePanes/InternetAccounts.prefPane" 2>/dev/null \
  || echo "    (Open System Settings → Internet Accounts manually.)"

# ── 3. grant calendar permission (triggers the popup) ───────────────
step "Granting Bella permission to read your calendar"
echo "    A popup will ask to allow Calendar access — click OK / Allow."
pause
"$RUNTIME/bin/bella-reader" 60 >/dev/null 2>&1
if "$RUNTIME/bin/bella-reader" 5 >/dev/null 2>&1; then
  ok "Calendar access granted"
else
  echo "  ⚠ Not granted yet. Opening Privacy settings — enable 'bella-reader'."
  open "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars" 2>/dev/null || true
fi

# ── 4. test ─────────────────────────────────────────────────────────
step "Firing a test notification"
python3 "$SRC_DIR/src/bella_reminder.py" --test
ok "If you saw a banner + heard a chime, Bella is working."

# ── done ────────────────────────────────────────────────────────────
bold "\n🎉 Done. Bella is live and watching every 60 seconds."
echo "   Logs:   $RUNTIME/logs/bella.log"
echo "   Pause:  launchctl bootout gui/\$(id -u)/$LABEL"
echo "   Resume: double-click setup.command again"
pause
