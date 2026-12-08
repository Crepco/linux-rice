#!/usr/bin/env bash
# Installs the Shizuku SDDM theme. Does NOT switch your login manager on; after
# previewing, run:  sudo systemctl enable sddm
set -euo pipefail
[ "$EUID" -eq 0 ] || exec sudo "$0" "$@"
user="${SUDO_USER:?run this as your own user, it will ask for sudo}"
home="$(getent passwd "$user" | cut -d: -f6)"
dir="$(cd "$(dirname "$0")" && pwd)"
dst=/usr/share/sddm/themes/shizuku

install -d "$dst" /etc/sddm.conf.d
install -m644 "$dir"/shizuku/{Main.qml,metadata.desktop,theme.conf} "$dst/"
# only these two belong to you, so changing wallpaper updates the login screen
for f in theme.conf.user background.jpg; do
    [ -e "$dst/$f" ] || install -m644 /dev/null "$dst/$f"
    chown "$user" "$dst/$f"
done
printf '[Theme]\nCurrent=shizuku\n' > /etc/sddm.conf.d/shizuku.conf

# fill in the current wallpaper and colours
sudo -u "$user" HOME="$home" python3 - "$home/.config/quickshell/scripts/wallpaper.py" <<'PY'
import importlib.util, json, sys
spec = importlib.util.spec_from_file_location("wallpaper", sys.argv[1])
w = importlib.util.module_from_spec(spec); spec.loader.exec_module(w)
w.apply_sddm(json.loads(w.THEME.read_text())["colors"])
PY

echo "Theme installed. Preview:  sddm-greeter-qt6 --test-mode --theme $dst"
