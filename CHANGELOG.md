# Changelog

## 2027-01 (latest) — Rename it

- **Rename it**: say "call yourself Friday" (or run `nexus --rename Friday --also Fri,Jay`) and the
  widget's title, tooltip, approval card and hints use the new name right away; it wakes to the new
  name too. "also answer to Jay" / "stop answering to Jay" manage extra names. Needs NEXUS from
  2027-01 or later (`git -C ~/NEXUS pull`).

## 2027-01 (later) — Phone app, Away mode, Phonon

- **Phone tab** in the widget: Away mode switch (and Meta+Alt+A), pairing the NEXUS iPhone app with a
  QR code, paired phones with a per-phone "can approve" switch and unpair.
- Setup asks about Phonon 2.5 speech recognition (`nexus --setup-phonon`) and the phone app over
  Tailscale (installs `tailscale`, enables `tailscaled`, makes you its operator). Adds `qrencode` and
  `openssl`, and NEXUS's `phone` extra.
- From NEXUS: offline mode (`[general] offline = true`), and Away mode recognising KDE's lock screen.

## 2027-01 — Agents and Memory

- **Agents tab** in the widget: start a goal, follow the live plan and action log, pause / resume /
  stop, earlier runs, scheduled goals with a remove button. Risky categories (deleting, sending,
  spending, installing, passwords, system settings) always ask first.
- **Memory tab**: drop or pick files (PDF, DOCX, TXT, MD, CSV, XLSX, images) or type notes; kept and
  indexed locally; search, rename, tag, switch off, view, delete. Remembered facts with pin/delete.
  Replies say which Memory items they used.
- The installer adds `poppler` (PDF text for the Memory library).
- Everything else new in NEXUS arrives with the update: optional cloud models with a spending limit,
  MCP servers, untrusted-content protection, answer cards, diff review, the Python sandbox, the
  WhatsApp bot, pointing, screen-watch sessions, timers and stopwatch, RSS headlines, and more
  (see the NEXUS changelog).

## Earlier

- Setup asks whether you want cute mode and a voice ID per mode; updating keeps your config.
- Native Plasma widget, live captions in the panel, KDE shortcuts, KWin backend, ydotool input,
  welcome back after the lock screen, two characters.
