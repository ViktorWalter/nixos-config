#!/usr/bin/env bash
# Copy geteduroam EAP-TLS material to a directory readable by the
# wpa_supplicant user and repoint the NetworkManager profile(s) to it.
#
# Usage: run as your normal user after `geteduroam-cli`.
#   eduroam-install-certs.sh [--up]
#     --up   also activate the eduroam profile (this will leave your current Wi-Fi)
set -euo pipefail

SRC="${XDG_DATA_HOME:-$HOME/.local/share}/geteduroam"
# Must live under /etc: the NixOS wpa_supplicant unit runs in a chroot
# (RootDirectory=/run/wpa_supplicant) that only sees /nix/store and /etc.
DEST="/etc/eduroam"
OLD_DEST="/var/lib/eduroam"
FILES=(ca-cert.pem client-cert.pem private-key.pem)
WPA_USER="wpa_supplicant"

die() { echo "error: $*" >&2; exit 1; }

[[ $EUID -ne 0 ]] || die "run as your normal user (sudo is used where needed), not root"

for f in "${FILES[@]}"; do
  [[ -r "$SRC/$f" ]] || die "$SRC/$f not found - run geteduroam-cli first"
done

getent passwd "$WPA_USER" >/dev/null \
  || die "user '$WPA_USER' does not exist - enable networking.networkmanager (or networking.wireless) and rebuild"

echo "Installing certificates to $DEST ..."
sudo install -d -m 750 -o root -g "$WPA_USER" "$DEST"
for f in "${FILES[@]}"; do
  sudo install -m 640 -o root -g "$WPA_USER" "$SRC/$f" "$DEST/$f"
done

sudo rm -rf "$OLD_DEST"

mapfile -t PROFILES < <(
  nmcli -t -f NAME connection show | grep -F '(from geteduroam)' || true
)
((${#PROFILES[@]})) || die "no '(from geteduroam)' NetworkManager profile found - run geteduroam-cli first"

EDUROAM_PROFILE=""
for p in "${PROFILES[@]}"; do
  eap="$(nmcli -g 802-1x.eap connection show "$p")"
  if [[ "$eap" != "tls" ]]; then
    echo "Skipping '$p' (EAP method '$eap' does not use certificate files)"
    continue
  fi
  echo "Updating profile '$p' ..."
  # nmcli validates cert files as the calling user, who cannot read $DEST
  sudo nmcli connection modify "$p" \
    802-1x.ca-cert "$DEST/ca-cert.pem" \
    802-1x.client-cert "$DEST/client-cert.pem" \
    802-1x.private-key "$DEST/private-key.pem"
  EDUROAM_PROFILE="${EDUROAM_PROFILE:-$p}"
done

if [[ "${1:-}" == "--up" && -n "$EDUROAM_PROFILE" ]]; then
  echo "Activating '$EDUROAM_PROFILE' ..."
  nmcli connection up "$EDUROAM_PROFILE"
fi

echo "Done."
