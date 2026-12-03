{ hostName, athame-flake, nixpkgs-legacy-sup, fresh-pkgs, config, pkgs, lib, self, ... }:
{
  imports = [
    ./zsh/zsh.nix
    ./nvim/nvim.nix
    ./i3/i3.nix
    ./conky/conky.nix
    ./theme/theme.nix
    ./urxvt/urxvt.nix
    ./rofi/rofi.nix
    ./x11/x11.nix
    ./tray/tray.nix
    ./notify/notify.nix
    ./tmux/tmux.nix
    ./git/git.nix
    ./other/other.nix
    ./neofetch/neofetch.nix
    ./pass/pass.nix
    ./xkb/xkb.nix
    ./joplin/joplin.nix
    ./teams/teams.nix
    ./mail/mail.nix
    ./directories/directories.nix
  ]
++ lib.optionals  (lib.strings.trim hostName == "viktorPC") [
  ./picom/picom.nix
  ./kodi/kodi.nix
];
}
