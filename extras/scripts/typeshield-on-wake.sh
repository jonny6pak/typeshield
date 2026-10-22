#!/bin/bash
set -euo pipefail

TSCTL="$HOME/Library/Scripts/typeshieldctl"
TS_LABEL="com.typeshield.agent"

if launchctl print "gui/$(id -u)/$TS_LABEL" >/dev/null 2>&1; then
  "$TSCTL" start >/dev/null 2>&1 || true
fi

exit 0
