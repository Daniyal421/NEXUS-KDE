#!/usr/bin/env bash
# Remove NEXUS-KDE's Plasma pieces: the widget, shortcuts, window rule and autostart entry.
# NEXUS itself (~/NEXUS, ~/.config/nexus with your settings and keys, the models) is kept
# unless you pass --all. Packages are left installed.
set -euo pipefail
ALL=0
[[ "${1:-}" == "--all" ]] && ALL=1

pkill -u "$USER" -f '\.venv/bin/nexus$' 2>/dev/null || true
kpackagetool6 -t Plasma/Applet -r org.nexus.assistant >/dev/null 2>&1 || true
for id in nexus-toggle nexus-talk nexus-explain nexus-peek; do
    rm -f "$HOME/.local/share/applications/$id.desktop"
    kwriteconfig6 --file kglobalshortcutsrc --group services --group "$id.desktop" --key _launch --delete 2>/dev/null || true
done
kwriteconfig6 --file kwinrulesrc --group nexus-hidden-browser --key Description --delete 2>/dev/null || true
rules="$(kreadconfig6 --file kwinrulesrc --group General --key rules 2>/dev/null || true)"
rules="$(tr ',' '\n' <<<"$rules" | grep -vx nexus-hidden-browser | paste -sd, -)"
kwriteconfig6 --file kwinrulesrc --group General --key rules "$rules"
kwriteconfig6 --file kwinrulesrc --group General --key count "$(tr ',' '\n' <<<"$rules" | grep -c . || true)"
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
rm -f "$HOME/.config/autostart/nexus.desktop" "$HOME/.local/bin/nexus" \
      "$HOME/.local/share/plasma/shells/org.kde.plasma.desktop/contents/updates/nexus-add-widget.js"
echo "Removed the NEXUS widget, shortcuts, window rule and autostart entry."
if (( ALL )); then
    rm -rf "$HOME/NEXUS" "$HOME/.config/nexus" "$HOME/.local/share/nexus" "$HOME/.cache/nexus" "$HOME/.local/state/nexus"
    echo "Also removed NEXUS, its settings, keys, memories and voices. (Ollama models: 'ollama rm <name>'.)"
else
    echo "NEXUS itself, your settings and its memories are still in ~/NEXUS and ~/.config/nexus (./uninstall.sh --all removes them)."
fi
echo "If you allowed typing/clicking: sudo rm /etc/udev/rules.d/80-nexus-uinput.rules (and 'sudo gpasswd -d $USER input')."
