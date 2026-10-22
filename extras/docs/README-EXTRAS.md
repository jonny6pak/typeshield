# TypeShield extras (optional)

These helpers are optional. They sit outside the main TypeShield binary.

## What is included

1) com.typeshield.autorestart-smart (opt-in)
- Runs every 5 seconds while you are logged in
- Exits quietly unless it detects a problem
- If TypeShield is missing or not loaded, it does nothing
- Rate-limits restarts to once per 60 seconds
- The main TypeShield LaunchAgent already uses `KeepAlive`, so launchd should
  restart a process that exits. This helper additionally scans recent logs for
  disabled event taps; because the scan does not consume a fresh event and the
  log may contain old entries, it can trigger unnecessary restarts.

2) com.typeshield.onwake
- Runs at login and asks `typeshieldctl` to start TypeShield if it is
  registered; it does not terminate an already-running process. Its LaunchAgent
  has no sleep/wake trigger, so it does not
  guarantee a restart after wake.
- The main TypeShield LaunchAgent already starts at login. Keep this helper
  only if testing shows it resolves a specific login or wake-related problem.

Neither helper is required for normal operation. Neither is installed by
default. The auto-restart helper remains opt-in while its log-based restart
behavior is unverified.

## Install

From the repo root:

```bash
./extras/install.sh
```

Opt in to the login helper:

```bash
./extras/install.sh --enable-onwake
```

To explicitly include the auto-restart helper after testing it:

```bash
./extras/install.sh --enable-auto-restart
```

Both helpers can be selected together by passing both options.

## Uninstall

```bash
./extras/uninstall.sh
```

## Logs

- /tmp/ts-smart.log and /tmp/ts-smart.err
- /tmp/ts-onwake.log and /tmp/ts-onwake.err
