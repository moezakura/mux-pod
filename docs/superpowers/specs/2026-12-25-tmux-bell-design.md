# tmux bell alerts on Android

When omp finishes or waits for input, the user wants the phone equivalent of a terminal bell in niri. A bell does not identify its sender or reason. Other programs can ring it too.

## What the user sees

Android shows exactly the tmux `window_name` as the alert title. No body, subtitle, server, session, pane, index, prefix or summary. Android controls app identification and time. Skip an empty name rather than invent one. Use a separate alert channel from the silent foreground service. Update an existing notification for the same window; never merge different windows by name.

Tapping opens the corresponding saved connection, session and window. Route by IDs, not title. Resolve the current window index before navigation and never open a different window if the target disappeared. Support a running app and a cold start. Never put credentials in the notification.

## Monitoring

Background alerts is an Android-only switch on saved tmux connections, off by default. Store opt-ins locally by connection ID. Request notification permission on enable. Show permission or connection failure instead of silently indicating success. Use existing saved credentials, proxy settings, executable resolution and host trust checks. Do not prompt for secrets in the background.

An app-level monitor owns at most one extra SSH connection per selected server, independent of the terminal route. A temporary indexed `alert-bell` hook on the remote tmux server reports window events across sessions. Send only IDs from the hook, resolve names as data on events, never interpolate window names into shell commands. Preserve other hooks and remove only our own registration on shutdown. No daemon, tmux.conf edits, capture polling or raw pane stream. No changes to Kitty or the existing Alerts list.

Keep the existing foreground service alive while any monitor needs it. Monitoring requests neither CPU nor Wi-Fi locks. Stop reconnect attempts offline, resume on network return and back off transient failures. Do not loop on authentication or trust failures. Disable, connection deletion and app teardown release resources. Doze may delay events; no replay after disconnect or process death.

## Acceptance

Check active and inactive windows, duplicate names, punctuation, opt-out, network recovery, service ownership and cleanup. On Waydroid inspect the Android notification extras and tap destination after leaving the terminal. Compare idle and busy non-bell output, check lock state and confirm that only bell events trigger metadata lookups. This measures traffic and wake behavior, not phone battery life.
