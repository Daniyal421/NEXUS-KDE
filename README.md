# NEXUS for KDE Plasma

[NEXUS](https://github.com/Daniyal421/NEXUS) is a local-first, voice-native AI companion:
it runs its language model, speech recognition and voices on your own machine, remembers
things for you, and can drive your desktop. This repo brings it to **KDE Plasma 6** as a
proper part of the desktop:

- **A native Plasma widget**: an orb in your panel that opens the chat. It uses Plasma's own
  components and colours, so it follows your theme (light or dark) like any other applet.
  Replies stream in, tool steps show as they happen, and anything risky pops up an
  **Allow / Deny** card first.
- **Live captions in the panel**: while you talk, what NEXUS hears appears next to the orb;
  while it answers, the reply streams in there too (long ones scroll), then it tucks away.
  No need to open the chat. Turn them off or change their width in the widget's settings.
- **KDE keyboard shortcuts**: Meta+A opens the chat, Meta+Space talks, Meta+X explains the
  text you've highlighted, Meta+Shift+B shows the browser NEXUS uses for web tasks.
- **A KWin backend**: NEXUS can list, focus, move, resize, hide and close windows and switch
  virtual desktops ("put Kate on desktop 2", "close Konsole"), take screenshots with
  Spectacle to answer "what's on my screen?", and silence notifications for Do Not Disturb.
- Optionally, **typing and clicking** for you through ydotool.
- **Welcome back after the lock screen**: when you unlock (Plasma locks after 5 minutes away
  by default, not while a video plays), NEXUS says how long you were gone, what came in and
  what you were doing before you left. "Lock my computer" works by voice too.
- **Two characters**: normal mode is a refined, dry-witted British AI butler who calls you
  "Sir"; cute mode is a shy, playful femboy. With an ElevenLabs key both speak through
  ElevenLabs (normal: the "Daniel" voice); without one, natural local voices (Kokoro). If you often have a blocked nose, set
  `blocked_nose = true` under `[voice]` in `~/.config/nexus/config.toml` and NEXUS undoes the
  m→b, n→d it causes ("lock by cobputer").

It's the same NEXUS as the Hyprland edition: one codebase, so new features arrive on KDE too.

## Install

On an Arch-based system that already runs Plasma 6 (Arch, EndeavourOS, CachyOS, Garuda…),
open Konsole:

```bash
sudo pacman -S --needed git
git clone https://github.com/Daniyal421/NEXUS-KDE
cd NEXUS-KDE
./install.sh
```

It asks everything first (panel, shortcuts, autostart, typing/clicking, your city, whether
you want cute mode, an optional ElevenLabs API key and a voice ID for each mode, other
optional keys), then installs on its own. Roughly 10 GB of downloads, mostly the AI models.
When it finishes, click the orb in your panel or press **Meta+A**.

```text
./install.sh             interactive
./install.sh --yes       defaults, no questions (keys from the environment)
./install.sh --dry-run   print every step, change nothing
./uninstall.sh           remove the widget, shortcuts, window rule and autostart
./uninstall.sh --all     …and NEXUS itself with its settings and memories
```

### What it installs and changes

| | |
|---|---|
| Packages | Ollama (CUDA build if an NVIDIA driver is already working), Python/uv, cmake, ffmpeg, PortAudio, Spectacle, ydotool, wl-clipboard, Qt WebSockets, plasma5support |
| `~/NEXUS` | NEXUS, with its own Python environment; `nexus` is linked into `~/.local/bin` |
| `~/whisper.cpp` | Speech recognition, built for your GPU or CPU, with its models |
| `~/.config/nexus` | Settings and any keys you typed in (mode 600, never logged) |
| Plasma | The widget (`org.nexus.assistant`), four custom shortcuts, one KWin window rule (keeps NEXUS's browser window out of sight), `~/.config/autostart/nexus.desktop` |
| System | Nothing, unless you allow typing/clicking: then one udev rule for `/dev/uinput` and the `input` group |

GPU drivers are left alone. Without a working NVIDIA driver, everything runs on the CPU (slower
replies, same features).

### API keys (all optional)

| Asked for | Stored in | Used for |
|---|---|---|
| ElevenLabs key + voice ID | `~/.config/nexus/secrets/elevenlabs.key` | A cloud voice for cute mode. Without it, a local voice |
| Calendar iCal URL | `~/.config/nexus/calendar-url` | "What's on today?", reminders |
| Home Assistant URL + token | `config.toml` + `~/.config/nexus/hass-token` | Smart-home control |

## Updating

```bash
cd ~/NEXUS-KDE && git pull && ./install.sh
```

This updates NEXUS and the widget and skips what's already downloaded. Your settings stay as
they are, except what it asks about: whether you want cute mode, and the ElevenLabs voice ID
for each mode (press Enter to keep what you have). Normal mode becomes the butler personality if it isn't already. It
saves a backup of your config first.

## Using it

- **Meta+A** opens the fullscreen HUD (core, system gauges, agents, chat); **Esc** closes it. Saying
  the wake word floats the core over the screen without taking clicks.
- **Click the orb** to chat in the popup. **Middle-click** it, or press Meta+Space, to talk.
- **Captions** show next to the orb in a horizontal panel while you talk and while NEXUS
  replies; they hide while the chat is open. Right-click the orb → *Configure NEXUS…* to
  switch them off or set their width.
- Right-click the orb for a new conversation, switching cute/normal mode, or the settings file.
- Highlight text anywhere and press **Meta+X**: NEXUS explains it (passwords and keys are
  detected and never sent to the model).
- Shortcuts can be changed in **System Settings → Keyboard → Shortcuts** (look for "NEXUS").
- **Agents tab**: give NEXUS a goal ("find three budget mechanical keyboards and save a
  comparison to my notes") and it plans and works through it in the background with its tools.
  The plan, every action and its result show live; Pause, Resume and Stop are right there.
  Deleting files, sending messages, spending money, installing software, entering passwords and
  changing system settings always ask first. Scheduled goals ("every weekday at 9, have the
  agent …") are listed with a remove button; only you can create them.
- **Memory tab**: drop files on it or click to choose (PDF, DOCX, TXT, MD, CSV, XLSX, images), or
  type a note. Everything is kept and indexed on your computer; when you ask something, NEXUS
  uses only the passages that match and says which items it used. Search, rename, tag, switch
  an item off, view its text or delete it (deleting removes its index too). The *Remembered
  facts* tab lists what NEXUS has learned about you, with pin and delete.
- **Phone tab**: **Away mode** (also Meta+Alt+A or "I'm heading out"): power-saver, screen
  off and locked (KDE's own lock screen), mic off, kept awake even with the lid shut, while NEXUS
  and its agents keep working for your phone. Unlock to come back. Below it, pair the **NEXUS
  phone app**: a Home Screen web app for the iPhone (chat, hold-to-talk, approvals, agents,
  memory uploads) over your own Tailscale network. Setup asks about it; afterwards run
  `sudo tailscale up` and `nexus --setup-phone`. Details: NEXUS's
  [docs/PHONE.md](https://github.com/Daniyal421/NEXUS/blob/master/docs/PHONE.md).
- **Phonon 2.5** speech recognition (offline, on the CPU) is offered during setup; whisper.cpp
  stays as the fallback.

## How it fits together

```
 Plasma panel                     NEXUS daemon (~/NEXUS)                 KWin
 ┌──────────────┐  WebSocket   ┌───────────────────────────┐  D-Bus +   ┌──────┐
 │ NEXUS widget │◄────────────►│ bridge ─► shell socket    │  scripts   │      │
 └──────────────┘ 127.0.0.1 +  │ orchestrator, tools,      │◄──────────►│ KWin │
 Meta+A etc. ──► nexus --toggle│ approvals, memory, voice  │            └──────┘
                (control socket)└───────────────────────────┘  Spectacle, ydotool
```

The widget is only a view: every permission check and approval is enforced by the daemon.
Its link is a WebSocket because Plasma widgets can't open Unix sockets; it listens on
127.0.0.1 only, needs a random token from a file only you can read
(`$XDG_RUNTIME_DIR/nexus/ws.json`), checks that the connection comes from your own user,
and refuses web pages. The KWin backend talks to KWin over your session's D-Bus.

## Troubleshooting

- **The orb says "NEXUS isn't running"**: click *Start NEXUS*, or run `nexus` in Konsole to
  see what it says. `nexus --diagnose` checks every part (the `kde` line covers KWin,
  Spectacle and ydotool).
- **Shortcuts do nothing**: log out and back in once after installing; check for clashes in
  System Settings → Shortcuts.
- **"ydotool failed"**: typing/clicking needs the option you skipped at install, or a re-login
  after allowing it.
- Install log: `~/.cache/nexus-kde-install-<date>.log`. Re-running `./install.sh` is safe.

## Related

- [NEXUS](https://github.com/Daniyal421/NEXUS): the assistant itself (shared with the Hyprland edition)
- [hyprland-ecosystem](https://github.com/Daniyal421/hyprland-ecosystem): the full Hyprland desktop with NEXUS
