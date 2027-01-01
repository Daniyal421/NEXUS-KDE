# Changelog

## 2027-01 (latest) — The HUD

- **Meta+A opens a fullscreen HUD**: a glass core that reacts to NEXUS's voice and yours, live
  processor / memory / graphics / battery rings with network, agents on the left and the chat, memory
  and phone on the right. Esc, ✕ or switching away closes it. It uses KDE's accent colour, so with
  *Accent colour from wallpaper* on it matches your wallpaper. Clicking the orb still opens the
  popup; turn the HUD off in the widget's settings to have Meta+A open the popup again.
- **The wake word floats the core over the screen**, see-through: it never takes clicks or the
  keyboard, shows what you said and the reply, and fades a few seconds later.
- **New type in the HUD**: Iosevka when it's installed (`ttc-iosevka` on Arch), otherwise the
  bundled Inter (SIL Open Font License). A real scale: a big light clock, a bold status line and
  medium-weight labels. The chat panel keeps Plasma's own font, as the rest of the desktop does.
- **A neural orb** at the centre: a sphere of glowing grains with a faint web of filaments and a
  hot core, drawn by a GPU shader in your accent colour. It drifts when idle, churns while
  thinking and swells with the voice. (Look inspired by OpenUltron's orb; the shader is our own.)
- **Liquid glass**: the HUD frosts your Plasma wallpaper and its panels are glass over it (they
  refract what's behind, with a soft shadow, a top sheen and a bright edge). System stats are ring
  gauges, the core is a glass orb inside concentric rings that ripple with the voice, and the
  buttons are glass circles with Breeze icons. Your desktop font, sentence case, tabular figures.
- **A greeting** when NEXUS comes online, and **short sound effects** (open, listen, done,
  error). Switch either off, or the wake-word HUD, in NEXUS (`[ui] hud_on_wake / hud_boot /
  hud_sounds`, or Settings → HUD on Hyprland).
- Everything is original artwork and sound. Needs NEXUS from 2027-01 or later (`git -C ~/NEXUS pull`).

## 2027-01 — Rename it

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
