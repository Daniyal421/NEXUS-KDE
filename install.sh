#!/usr/bin/env bash
# NEXUS for KDE Plasma: the local voice assistant, with a native Plasma panel widget,
# KDE keyboard shortcuts and a KWin backend, on an Arch-based system that already runs
# Plasma 6. Asks every question first, then runs on its own.
#
#   ./install.sh              interactive
#   ./install.sh --yes        accept the defaults (API keys can come from the environment)
#   ./install.sh --dry-run    show what would happen, change nothing
#   ./install.sh --help
#
# Unattended: WANT_PANEL WANT_SHORTCUTS WANT_AUTOSTART WANT_INPUT WANT_EXTRA_MODELS (y/n),
# NEXUS_CITY, ELEVENLABS_API_KEY, ELEVENLABS_VOICE_ID, NEXUS_CALENDAR_URL, NEXUS_HASS_URL,
# NEXUS_HASS_TOKEN can be set in the environment.
#
# Safe to re-run. Nothing outside your home is changed except packages, and (only if you
# say yes to typing/clicking) one udev rule for /dev/uinput.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NEXUS_REPO="${NEXUS_REPO:-Daniyal421/NEXUS}"
NEXUS_DIR="${NEXUS_DIR:-$HOME/NEXUS}"
WHISPER_DIR="$HOME/whisper.cpp"
PLASMOID_ID="org.nexus.assistant"
OLLAMA_MODELS=(qwen3:4b-instruct qwen2.5-coder:3b nomic-embed-text gemma3:4b)
EXTRA_MODELS=(qwen3:4b qwen3:1.7b llama3.2:3b)
PACKAGES=(git base-devel python uv cmake curl ollama portaudio ffmpeg libnotify jq wl-clipboard poppler qrencode openssl
          spectacle ydotool qt6-websockets plasma5support kconfig)
STAMP="$(date +%Y%m%d-%H%M%S)"
LOG="$HOME/.cache/nexus-kde-install-$STAMP.log"

YES=0 DRY=0
for arg in "$@"; do
    case "$arg" in
        --yes|-y) YES=1 ;;
        --dry-run|-n) DRY=1 ;;
        --help|-h) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0 ;;
        *) echo "Unknown option: $arg (try --help)" >&2; exit 2 ;;
    esac
done

# ── output ───────────────────────────────────────────────────────────────
c_head=$'\033[1;35m' c_ok=$'\033[1;32m' c_warn=$'\033[1;33m' c_err=$'\033[1;31m' c_dim=$'\033[2m' c_off=$'\033[0m'
step() { printf '\n%s==>%s %s\n' "$c_head" "$c_off" "$*"; }
ok()   { printf '   %s✓%s %s\n' "$c_ok" "$c_off" "$*"; }
warn() { printf '   %s!%s %s\n' "$c_warn" "$c_off" "$*" >&2; WARNINGS+=("$*"); }
die()  { printf '%sError:%s %s\n' "$c_err" "$c_off" "$*" >&2; exit 1; }
WARNINGS=()

run() {  # run a command (or print it in --dry-run)
    if (( DRY )); then printf '   %s$ %s%s\n' "$c_dim" "$*" "$c_off"; return 0; fi
    "$@"
}
root() { run sudo "$@"; }

ask() {  # ask <var> <question> <default>
    local __var="$1" q="$2" def="${3:-}" ans
    if (( YES )); then printf -v "$__var" '%s' "${!__var:-$def}"; return; fi
    read -r -p "   $q ${def:+[$def] }" ans || true
    printf -v "$__var" '%s' "${ans:-$def}"
}
cfg_get() {  # cfg_get <dotted.key>: a value from the existing NEXUS config, or nothing
    python3 - "$HOME/.config/nexus/config.toml" "$1" 2>/dev/null <<'PY' || true
import sys, tomllib
try:
    d = tomllib.load(open(sys.argv[1], "rb"))
    for k in sys.argv[2].split("."):
        d = d[k]
    print(str(d).lower() if isinstance(d, bool) else d if isinstance(d, str) else "")
except Exception:
    pass
PY
}
ask_yn() {  # ask_yn <var> <question> <y|n>
    local __var="$1" q="$2" def="$3" ans hint
    [[ "$def" == y ]] && hint="Y/n" || hint="y/N"
    if [[ -n "${!__var:-}" ]]; then printf -v "$__var" '%s' "${!__var,,}"; return; fi
    if (( YES )); then printf -v "$__var" '%s' "$def"; return; fi
    read -r -p "   $q [$hint] " ans || true
    ans="${ans:-$def}"; ans="${ans,,}"
    [[ "$ans" == y* ]] && printf -v "$__var" y || printf -v "$__var" n
}
ask_secret() {  # ask_secret <var> <question>   (input hidden; env var of the same name wins)
    local __var="$1" q="$2" ans=""
    if [[ -n "${!__var:-}" ]] || (( YES )); then return; fi
    read -r -s -p "   $q (Enter to skip): " ans || true
    echo
    printf -v "$__var" '%s' "$ans"
}
write_secret() {  # write_secret <file> <value>: private file, value never echoed or logged
    local f="$1" v="$2"
    [[ -n "$v" ]] || return 0
    if (( DRY )); then printf '   %s(would write %s, mode 600)%s\n' "$c_dim" "$f" "$c_off"; return; fi
    mkdir -p "$(dirname "$f")"
    ( umask 077; printf '%s\n' "$v" > "$f" )
    chmod 600 "$f"
}
pacman_retry() {  # a stalled mirror shouldn't end the install
    local try
    for try in 1 2 3 4; do
        root pacman "$@" && return 0
        (( try < 4 )) || break
        warn "pacman hit a download problem (try $try of 4); retrying in $((try * 15)) s"
        sleep $((try * 15))
    done
    return 1
}
download() {  # download <url> <dest> (skips files already there)
    [[ -s "$2" ]] && return 0
    run mkdir -p "$(dirname "$2")"
    run curl -fL --retry 3 -o "$2.part" "$1" && run mv "$2.part" "$2"
}
kwrite() {  # kwrite <file> <group…> -- <key> <value>
    local file="$1"; shift
    local groups=()
    while [[ "$1" != "--" ]]; do groups+=(--group "$1"); shift; done
    shift
    run "$KWRITE" --file "$file" "${groups[@]}" --key "$1" "$2"
}

# ── 1. checks and questions ──────────────────────────────────────────────
preflight() {
    step "Checking the system"
    command -v pacman >/dev/null || die "This installer is for Arch Linux and Arch-based systems (pacman)."
    [[ $EUID -ne 0 ]] || die "Run it as your normal user, not root (it uses sudo when needed)."
    command -v sudo >/dev/null || die "sudo is missing."
    curl -fsI --max-time 10 https://archlinux.org >/dev/null 2>&1 || die "No internet connection."
    mkdir -p "$(dirname "$LOG")"
    PLASMA_VERSION="$(plasmashell --version 2>/dev/null | awk '{print $2}' || true)"
    if [[ -z "$PLASMA_VERSION" ]]; then
        die "KDE Plasma isn't installed. Install it first (sudo pacman -S plasma-meta), or use the Hyprland edition."
    fi
    [[ "${PLASMA_VERSION%%.*}" -ge 6 ]] || die "Plasma $PLASMA_VERSION found; NEXUS-KDE needs Plasma 6."
    IN_PLASMA=n
    [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] && IN_PLASMA=y
    GPU_CUDA=n
    command -v nvidia-smi >/dev/null && nvidia-smi >/dev/null 2>&1 && GPU_CUDA=y
    if (( ! DRY )); then
        sudo -v || die "sudo didn't work."
        while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
    fi
    ok "Plasma $PLASMA_VERSION, user $USER$( ((DRY)) && echo ', dry run: nothing will change')"
    ok "GPU: $([[ $GPU_CUDA == y ]] && echo 'NVIDIA with a working driver (CUDA builds)' || echo 'CPU builds (no working NVIDIA driver found)')"
    [[ $IN_PLASMA == y ]] || ok "Not inside a Plasma session right now: the widget and shortcuts are set up for your next login"
}

questions() {
    step "A few questions first (then it runs on its own)"
    ask_yn WANT_PANEL "Add the NEXUS orb to your panel?" y
    ask_yn WANT_SHORTCUTS "Keyboard shortcuts (Meta+A chat, Meta+Space talk, Meta+X explain selection, Meta+Shift+B peek at its browser)?" y
    ask_yn WANT_AUTOSTART "Start NEXUS when you log in?" y
    echo "   ${c_dim}Typing and clicking for you (\"type this into Kate\") uses ydotool, which needs one udev"
    echo "   rule so your user can use /dev/uinput. Everything else works without it.${c_off}"
    ask_yn WANT_INPUT "Let NEXUS type and click (adds that udev rule and the 'input' group)?" n
    ask_yn WANT_EXTRA_MODELS "Also download extra Ollama models (${EXTRA_MODELS[*]}, ~7 GB)?" n
    ask_yn WANT_PHONON "Use Phonon 2.5 speech recognition (offline, CPU, more accurate; ~2.4 GB)?" y
    ask_yn WANT_PHONE "NEXUS phone app over Tailscale (installs tailscale and starts tailscaled at boot)?" y
    echo
    echo "   ${c_dim}Keys are stored only in ~/.config/nexus (readable by you alone), never in logs.${c_off}"
    ask NEXUS_CITY "Your city, for weather (e.g. London, UK; empty = ask later):" "${NEXUS_CITY:-}"
    echo "   ${c_dim}NEXUS has two modes you switch between by voice: normal (a refined British butler who"
    echo "   calls you Sir) and, if you like, cute (a shy, playful femboy).${c_off}"
    ask_yn WANT_CUTE "Include cute mode?" "$([[ "$(cfg_get modes.cute_enabled)" == false ]] && echo n || echo y)"
    if [[ -s "$HOME/.config/nexus/secrets/elevenlabs.key" ]]; then
        echo "   ${c_dim}An ElevenLabs key is already saved; press Enter to keep it.${c_off}"
        HAVE_KEY=y
    fi
    ask_secret ELEVENLABS_API_KEY "ElevenLabs API key (optional cloud voices for both modes; without it local voices are used)"
    [[ -n "${ELEVENLABS_API_KEY:-}" ]] && HAVE_KEY=y
    if [[ "${HAVE_KEY:-n}" == y ]]; then
        # Enter keeps what your config has now (an older config kept cute mode's voice in [voice.tts])
        local cur_cute cur_normal
        cur_cute="$(cfg_get modes.cute.elevenlabs_voice_id)"; cur_cute="${cur_cute:-$(cfg_get voice.tts.elevenlabs_voice_id)}"
        cur_normal="$(cfg_get modes.normal.elevenlabs_voice_id)"
        ask NORMAL_VOICE_ID "ElevenLabs voice ID for normal mode (Daniel = onwK4e9ZLuTAKqWW03F9):" "${NORMAL_VOICE_ID:-${cur_normal:-onwK4e9ZLuTAKqWW03F9}}"
        if [[ $WANT_CUTE == y ]]; then
            ask ELEVENLABS_VOICE_ID "ElevenLabs voice ID for cute mode:" "${ELEVENLABS_VOICE_ID:-${cur_cute:-StRtb6ay6TdEQrtx5ufA}}"
        fi
    fi
    # normal mode's personality is now the butler; an older config gets it on update
    if [[ -f "$HOME/.config/nexus/config.toml" && "$(cfg_get modes.normal.personality)" != sophisticated ]]; then
        WANT_BUTLER=y
    fi
    ask_secret NEXUS_CALENDAR_URL "Private iCal URL of your calendar"
    ask NEXUS_HASS_URL "Home Assistant URL (empty = none):" "${NEXUS_HASS_URL:-}"
    [[ -z "${NEXUS_HASS_URL:-}" ]] || ask_secret NEXUS_HASS_TOKEN "Home Assistant long-lived access token"
    echo
    echo "   Summary: panel=$WANT_PANEL shortcuts=$WANT_SHORTCUTS autostart=$WANT_AUTOSTART typing=$WANT_INPUT cute-mode=$WANT_CUTE phonon=${WANT_PHONON:-n} phone=${WANT_PHONE:-n}" \
         "extra-models=$WANT_EXTRA_MODELS gpu=$([[ $GPU_CUDA == y ]] && echo cuda || echo cpu)"
    local go=y
    ask_yn go "Start? This takes a while (mostly downloads, ~10 GB)." y
    [[ $go == y ]] || die "Stopped; nothing was changed."
}

# ── 2. packages ──────────────────────────────────────────────────────────
packages() {
    step "Packages"
    local all=("${PACKAGES[@]}")
    [[ ${WANT_PHONE:-n} == y ]] && all+=(tailscale)
    if [[ $GPU_CUDA == y ]]; then
        all=("${all[@]/#ollama/ollama-cuda}")
        all+=(cuda)
    fi
    pacman_retry -S --needed --noconfirm "${all[@]}" \
        || die "Package install kept failing; check the connection or mirrors, then run ./install.sh again"
    KWRITE="$(command -v kwriteconfig6 || true)"
    [[ -n "$KWRITE" ]] || die "kwriteconfig6 is missing (it comes with Plasma 6's kconfig package)."
    ok "Packages done"
}

# ── 3. NEXUS itself ──────────────────────────────────────────────────────
whisper_build() {
    local build="build" flags=(-DCMAKE_BUILD_TYPE=Release)
    if [[ $GPU_CUDA == y ]]; then
        build="build-cuda"
        flags+=(-DGGML_CUDA=ON)
        local cap
        cap="$(nvidia-smi --query-gpu=compute_cap --format=csv,noheader 2>/dev/null | head -1 | tr -d '.')"
        [[ -n "$cap" ]] && flags+=("-DCMAKE_CUDA_ARCHITECTURES=$cap")
        export PATH="/opt/cuda/bin:$PATH"
    fi
    WHISPER_BUILD="$build"
    if [[ -x "$WHISPER_DIR/$build/bin/whisper-cli" && -x "$WHISPER_DIR/$build/bin/whisper-server" ]]; then
        ok "whisper.cpp already built"; return
    fi
    [[ -d "$WHISPER_DIR/.git" ]] || run git clone --depth 1 https://github.com/ggml-org/whisper.cpp.git "$WHISPER_DIR"
    run cmake -S "$WHISPER_DIR" -B "$WHISPER_DIR/$build" "${flags[@]}"
    run cmake --build "$WHISPER_DIR/$build" -j "$(nproc)" --config Release --target whisper-cli whisper-server
    ok "whisper.cpp built ($build)"
}

nexus_setup() {
    step "NEXUS"
    if [[ -d "$NEXUS_DIR/.git" ]]; then
        run git -C "$NEXUS_DIR" pull --ff-only || warn "couldn't update $NEXUS_DIR (local changes?)"
    else
        run git clone "https://github.com/$NEXUS_REPO.git" "$NEXUS_DIR"
    fi
    run uv venv --allow-existing --python /usr/bin/python3 "$NEXUS_DIR/.venv"
    run uv pip install --python "$NEXUS_DIR/.venv/bin/python" -e "${NEXUS_DIR}[voice,vision,companion,kde,phone]"
    ok "Python environment ready"

    whisper_build
    for m in small.en-q5_1 base.en; do
        download "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$m.bin" "$WHISPER_DIR/models/ggml-$m.bin"
    done
    local voices="$HOME/.local/share/nexus/voices" hf="https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_GB/alan/medium"
    download "$hf/en_GB-alan-medium.onnx" "$voices/en_GB-alan-medium.onnx"
    download "$hf/en_GB-alan-medium.onnx.json" "$voices/en_GB-alan-medium.onnx.json"
    for f in kokoro-v1.0.onnx voices-v1.0.bin; do
        download "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/$f" "$voices/kokoro/$f"
    done
    ok "Speech models and voices"

    root systemctl enable --now ollama.service 2>/dev/null || warn "couldn't start Ollama now (it starts on the next boot)"
    if (( ! DRY )); then for _ in $(seq 30); do curl -fs http://127.0.0.1:11434/api/version >/dev/null && break; sleep 1; done; fi
    local models=("${OLLAMA_MODELS[@]}")
    [[ "${WANT_EXTRA_MODELS:-n}" == y ]] && models+=("${EXTRA_MODELS[@]}")
    for m in "${models[@]}"; do run ollama pull "$m" || warn "couldn't download $m; later: ollama pull $m"; done
    ok "Language models"

    local cfg="$HOME/.config/nexus/config.toml"
    run mkdir -p "$HOME/.config/nexus/secrets"
    run chmod 700 "$HOME/.config/nexus" "$HOME/.config/nexus/secrets"
    local engine=kitten normal_engine=kokoro
    if [[ -n "${ELEVENLABS_API_KEY:-}" || -s "$HOME/.config/nexus/secrets/elevenlabs.key" ]]; then
        engine=elevenlabs normal_engine=elevenlabs
    fi
    if [[ -f "$cfg" ]]; then
        config_update "$cfg"
    elif (( ! DRY )); then
        sed -e "s#@LOCATION@#${NEXUS_CITY:-}#" -e "s#@ELEVENLABS_VOICE_ID@#${ELEVENLABS_VOICE_ID:-}#" \
            -e "s#onwK4e9ZLuTAKqWW03F9#${NORMAL_VOICE_ID:-onwK4e9ZLuTAKqWW03F9}#g" \
            -e "s#@CUTE_ENGINE@#$engine#" -e "s#@NORMAL_ENGINE@#$normal_engine#" -e "s#@CUTE_ENABLED@#$([[ ${WANT_CUTE:-y} == y ]] && echo true || echo false)#" -e "s#@WHISPER_BUILD@#$WHISPER_BUILD#g" -e "s#@HASS_URL@#${NEXUS_HASS_URL:-}#" \
            "$REPO/templates/config.toml" > "$cfg"
        chmod 600 "$cfg"
        ok "Wrote $cfg"
    fi
    write_secret "$HOME/.config/nexus/secrets/elevenlabs.key" "${ELEVENLABS_API_KEY:-}"
    write_secret "$HOME/.config/nexus/calendar-url" "${NEXUS_CALENDAR_URL:-}"
    write_secret "$HOME/.config/nexus/hass-token" "${NEXUS_HASS_TOKEN:-}"
    unset ELEVENLABS_API_KEY NEXUS_CALENDAR_URL NEXUS_HASS_TOKEN
    run mkdir -p "$HOME/.local/bin"
    run ln -sfn "$NEXUS_DIR/.venv/bin/nexus" "$HOME/.local/bin/nexus"
    ok "NEXUS configured ('nexus' command in ~/.local/bin)"
    if [[ ${WANT_PHONON:-n} == y ]]; then
        run "$NEXUS_DIR/.venv/bin/nexus" --setup-phonon --yes || warn "Phonon didn't install; whisper.cpp is used. Later: nexus --setup-phonon"
    fi
    if [[ ${WANT_PHONE:-n} == y ]]; then
        root systemctl enable --now tailscaled.service || warn "couldn't start tailscaled"
        root tailscale set --operator="$USER" 2>/dev/null || true   # lets NEXUS run `tailscale serve` without sudo
        ok "Tailscale installed. Next: sudo tailscale up (sign in), install Tailscale on the iPhone, then: nexus --setup-phone"
    fi
}

config_update() {  # config_update <cfg>: your answers into an existing config; the rest is kept
    local cfg="$1"
    local want_cute; want_cute="$([[ ${WANT_CUTE:-y} == y ]] && echo true || echo false)"
    if [[ "${HAVE_KEY:-n}" != y && "${WANT_BUTLER:-n}" != y && "$(cfg_get modes.cute_enabled)" == "${want_cute/true/}" ]]; then
        ok "Kept your existing NEXUS config ($cfg)"; return
    fi
    if (( DRY )); then
        printf '   %s(would set cute mode, the voices%s in %s)%s\n' "$c_dim" "$([[ ${WANT_BUTLER:-n} == y ]] && echo ' and the butler personality')" "$cfg" "$c_off"
        return
    fi
    cp -p "$cfg" "$cfg.bak-$(date +%Y%m%d-%H%M%S)"
    if HAVE_KEY="${HAVE_KEY:-n}" WANT_BUTLER="${WANT_BUTLER:-n}" WANT_CUTE="${WANT_CUTE:-y}" CUTE_ID="${ELEVENLABS_VOICE_ID:-}" NORMAL_ID="${NORMAL_VOICE_ID:-}" \
        "$NEXUS_DIR/.venv/bin/python" - "$cfg" <<'PY'
import os, sys, tomllib
from pathlib import Path
from nexus.core.config import save_user_settings

cfg = Path(sys.argv[1])
current = tomllib.load(cfg.open("rb")).get("modes", {}).get("current", "") or "normal"
cute, normal = os.environ["CUTE_ID"], os.environ["NORMAL_ID"]
want_cute = os.environ["WANT_CUTE"] == "y"
upd = {"modes": {"cute_enabled": want_cute, "normal": {}}}
if not want_cute and current == "cute":
    current = upd["modes"]["current"] = "normal"  # it can't stay in a mode that's gone
if os.environ["HAVE_KEY"] == "y" and normal:
    upd["modes"]["normal"].update(engine="elevenlabs", elevenlabs_voice_id=normal)
    upd["voice"] = {"tts": {"local_fallback": "kokoro"}}
    if current == "normal":
        upd["voice"]["tts"].update(engine="elevenlabs", elevenlabs_voice_id=normal)
    if want_cute and cute:
        upd["modes"]["cute"] = {"engine": "elevenlabs", "elevenlabs_voice_id": cute}
        if current == "cute":
            upd["voice"]["tts"].update(engine="elevenlabs", elevenlabs_voice_id=cute)
if os.environ["WANT_BUTLER"] == "y":
    upd["modes"]["normal"]["personality"] = "sophisticated"
if current == "normal":  # the voice and personality you hear now follow the normal preset
    personality = upd["modes"]["normal"].get("personality") or tomllib.load(cfg.open("rb")).get("modes", {}).get("normal", {}).get("personality")
    if personality:
        upd["general"] = {"personality": personality}
save_user_settings(upd, cfg)
PY
    then
        chmod 600 "$cfg"
        ok "Updated your NEXUS config: cute mode $([[ ${WANT_CUTE:-y} == y ]] && echo on || echo off), voices$([[ ${WANT_BUTLER:-n} == y ]] && echo ', butler personality') (backup next to it)"
    else
        warn "couldn't update $cfg (left as it was; the backup is next to it)"
    fi
}

# ── 4. Plasma integration ────────────────────────────────────────────────
plasma_setup() {
    step "Plasma: widget, shortcuts, window rule, autostart"
    local pkg="$REPO/plasmoid/$PLASMOID_ID"
    if kpackagetool6 -t Plasma/Applet -s "$PLASMOID_ID" >/dev/null 2>&1; then
        run kpackagetool6 -t Plasma/Applet -u "$pkg" >/dev/null
    else
        run kpackagetool6 -t Plasma/Applet -i "$pkg" >/dev/null
    fi
    ok "NEXUS widget installed"

    if [[ $WANT_PANEL == y ]]; then
        local script="var done = false; panels().forEach(function (p) { if (!done && p.widgets('$PLASMOID_ID').length) done = true; });
if (!done && panels().length) { var p = panels()[0]; var w = p.addWidget('$PLASMOID_ID'); }"
        if [[ $IN_PLASMA == y ]] && run qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$script" >/dev/null 2>&1; then
            ok "NEXUS orb added to your panel"
        else
            run mkdir -p "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop/contents/updates"
            (( DRY )) || printf '%s\n' "$script" > "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop/contents/updates/nexus-add-widget.js"
            ok "The NEXUS orb appears in your panel at your next login"
        fi
    fi

    if [[ $WANT_SHORTCUTS == y ]]; then
        local apps="$HOME/.local/share/applications" id name key cmd
        run mkdir -p "$apps"
        while IFS='|' read -r id name key cmd; do
            if (( ! DRY )); then
                cat > "$apps/$id.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$name
Exec=$NEXUS_DIR/.venv/bin/nexus $cmd
Icon=dialog-messages
NoDisplay=true
X-KDE-GlobalAccel-CommandShortcut=true
EOF
            fi
            kwrite kglobalshortcutsrc services "$id.desktop" -- _launch "$key"
        done <<'EOF'
nexus-toggle|NEXUS: open or close the chat|Meta+A|--toggle
nexus-talk|NEXUS: talk now|Meta+Space|--activate
nexus-explain|NEXUS: explain the selected text|Meta+X|--explain
nexus-peek|NEXUS: show or hide its browser|Meta+Shift+B|--peek
nexus-away|NEXUS: Away mode (low power, keeps working)|Meta+Alt+A|--away on
EOF
        if [[ $IN_PLASMA == y ]]; then
            run qdbus6 org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel.reloadConfig >/dev/null 2>&1 || true
        fi
        ok "Shortcuts: Meta+A chat · Meta+Space talk · Meta+X explain selection · Meta+Shift+B its browser · Meta+Alt+A Away mode (change them in System Settings → Shortcuts)"
    fi

    # NEXUS's own browser window stays out of sight (its "hidden workspace" on Hyprland)
    local rule="nexus-hidden-browser"
    kwrite kwinrulesrc "$rule" -- Description "NEXUS: keep its browser out of sight"
    kwrite kwinrulesrc "$rule" -- wmclass "nexus-browser"
    kwrite kwinrulesrc "$rule" -- wmclassmatch 1
    for key in minimize skiptaskbar skippager skipswitcher; do
        kwrite kwinrulesrc "$rule" -- "$key" true
        kwrite kwinrulesrc "$rule" -- "${key}rule" 3   # 3 = apply initially, so --peek can still show it
    done
    local rules
    rules="$(kreadconfig6 --file kwinrulesrc --group General --key rules 2>/dev/null || true)"
    if [[ ",$rules," != *",$rule,"* ]]; then
        kwrite kwinrulesrc General -- rules "${rules:+$rules,}$rule"
        kwrite kwinrulesrc General -- count "$(( $(tr ',' '\n' <<<"${rules:+$rules,}$rule" | grep -c .) ))"
    fi
    [[ $IN_PLASMA == y ]] && run qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    ok "Window rule: NEXUS's browser starts hidden"

    if [[ $WANT_AUTOSTART == y ]]; then
        run mkdir -p "$HOME/.config/autostart"
        if (( ! DRY )); then
            cat > "$HOME/.config/autostart/nexus.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=NEXUS
Comment=Local voice assistant
Exec=$NEXUS_DIR/.venv/bin/nexus
Icon=dialog-messages
X-KDE-autostart-phase=2
EOF
        fi
        ok "NEXUS starts when you log in (~/.config/autostart/nexus.desktop)"
    fi
}

input_setup() {
    [[ $WANT_INPUT == y ]] || return 0
    step "Typing and clicking (ydotool)"
    local rule=/etc/udev/rules.d/80-nexus-uinput.rules
    if [[ ! -f "$rule" ]]; then
        printf 'KERNEL=="uinput", GROUP="input", MODE="0660", OPTIONS+="static_node=uinput"\n' | root tee "$rule" >/dev/null
        root udevadm control --reload-rules 2>/dev/null || true
        root udevadm trigger --name-match=uinput 2>/dev/null || true
    fi
    grep -qw input <<<"$(id -nG "$USER")" || root usermod -aG input "$USER"
    run systemctl --user enable ydotool.service >/dev/null 2>&1 || warn "couldn't enable the ydotool user service"
    ok "ydotool ready after your next login ($rule, 'input' group)"
}

main() {
    preflight
    questions
    exec > >(tee -a "$LOG") 2>&1   # log from here on (after the secret questions)
    packages
    nexus_setup
    plasma_setup
    input_setup

    if run "$NEXUS_DIR/.venv/bin/nexus" --diagnose >>"$LOG" 2>&1; then ok "NEXUS self-check passed"
    else warn "NEXUS self-check reported problems; see $LOG or run: nexus --diagnose"; fi

    step "Done"
    if (( ${#WARNINGS[@]} )); then
        echo "   Things to look at:"; printf '     - %s\n' "${WARNINGS[@]}"
    fi
    cat <<EOF
   Log: $LOG
   $(if [[ $IN_PLASMA == y && $WANT_AUTOSTART == y ]]; then echo "Starting NEXUS now: click the orb in your panel, or press Meta+A."; else echo "Log out and back in, then click the NEXUS orb in your panel (or press Meta+A)."; fi)
   Uninstall: ./uninstall.sh
EOF
    if [[ $IN_PLASMA == y && $WANT_AUTOSTART == y ]] && (( ! DRY )); then
        setsid "$NEXUS_DIR/.venv/bin/nexus" >/dev/null 2>&1 < /dev/null &
    fi
}

main
