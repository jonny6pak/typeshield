#!/bin/bash
set -euo pipefail

echo "TypeShield extras installer"
echo "This installs optional resilience helpers into your user account."

INSTALL_AUTORESTART=0
INSTALL_ONWAKE=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --enable-auto-restart) INSTALL_AUTORESTART=1 ;;
    --enable-onwake) INSTALL_ONWAKE=1 ;;
    *)
      echo "Usage: $0 [--enable-onwake] [--enable-auto-restart]" >&2
      exit 2
      ;;
  esac
  shift
done

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS_SRC="$ROOT_DIR/extras/scripts"
AGENTS_SRC="$ROOT_DIR/extras/launchagents"

# Backward-compatible fallback if called from inside extras/
if [ ! -d "$SCRIPTS_SRC" ]; then
  ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  SCRIPTS_SRC="$ROOT_DIR/scripts"
  AGENTS_SRC="$ROOT_DIR/launchagents"
fi
CTL_SRC="$ROOT_DIR/scripts/typeshieldctl"
if [ ! -f "$CTL_SRC" ]; then
  CTL_SRC="$ROOT_DIR/../scripts/typeshieldctl"
fi

SCRIPTS_DST="$HOME/Library/Scripts"
AGENTS_DST="$HOME/Library/LaunchAgents"

mkdir -p "$SCRIPTS_DST" "$AGENTS_DST" "$HOME/Library/Logs"
UID_NUM="$(id -u)"

install_helper() {
  local label="$1" p plist escaped_home temp_plist domain output status
  p="$AGENTS_SRC/$label.plist"
  plist="$AGENTS_DST/$label.plist"
  if [ ! -f "$plist" ]; then
    escaped_home="$(printf '%s\n' "$HOME" | sed 's/[\\&#]/\\&/g')"
    temp_plist="$(mktemp "$AGENTS_DST/.$label.XXXXXX")"
    sed "s#__HOME__#$escaped_home#g" "$p" > "$temp_plist"
    chmod 644 "$temp_plist"
    if ! plutil -lint "$temp_plist"; then
      rm -f "$temp_plist"
      echo "Invalid helper plist: $p" >&2
      return 1
    fi
    if ! ln "$temp_plist" "$plist"; then
      rm -f "$temp_plist"
      echo "Could not create helper plist: $plist" >&2
      return 1
    fi
    rm -f "$temp_plist"
  elif ! plutil -lint "$plist"; then
    echo "Existing helper plist is invalid; leaving it untouched: $plist" >&2
    return 1
  fi

  if [ "$(plutil -extract Label raw -o - "$plist")" != "$label" ]; then
    echo "Unexpected label in helper plist: $plist" >&2
    return 1
  fi

  domain="gui/$UID_NUM"
  launchctl enable "$domain/$label"
  if ! launchctl print "$domain/$label" >/dev/null 2>&1; then
    if output="$(launchctl bootstrap "$domain" "$plist" 2>&1)"; then
      :
    else
      status=$?
      if ! launchctl print "$domain/$label" >/dev/null 2>&1; then
        echo "Could not register optional helper $label (exit status $status): $output" >&2
        echo "Inspect with: launchctl print $domain/$label" >&2
        return "$status"
      fi
    fi
  fi
  launchctl kickstart "$domain/$label"
}

if [ "$INSTALL_ONWAKE" -eq 1 ]; then
  install -m 755 "$SCRIPTS_SRC/typeshield-on-wake.sh" "$SCRIPTS_DST/typeshield-on-wake.sh"
  install -m 755 "$CTL_SRC" "$SCRIPTS_DST/typeshieldctl"
  install_helper com.typeshield.onwake
fi
if [ "$INSTALL_AUTORESTART" -eq 1 ]; then
  install -m 755 "$SCRIPTS_SRC/typeshield-auto-restart.sh" "$SCRIPTS_DST/typeshield-auto-restart.sh"
  install -m 755 "$CTL_SRC" "$SCRIPTS_DST/typeshieldctl"
  install_helper com.typeshield.autorestart-smart
fi

echo "Optional helper installation complete:"
if [ "$INSTALL_ONWAKE" -eq 1 ]; then
  echo "  - com.typeshield.onwake"
fi
if [ "$INSTALL_AUTORESTART" -eq 1 ]; then
  echo "  - com.typeshield.autorestart-smart"
else
  echo "The auto-restart helper was not enabled."
fi
if [ "$INSTALL_ONWAKE" -eq 0 ] && [ "$INSTALL_AUTORESTART" -eq 0 ]; then
  echo "No helpers were selected. Use --enable-onwake or --enable-auto-restart to opt in."
fi
echo ""
echo "Core TypeShield LaunchAgent is not modified by this installer."
echo "Install the core agent separately with scripts/install-launchagent."
