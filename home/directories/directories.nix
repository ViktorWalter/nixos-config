{ config, lib, hostName, ... }:

{
  home.file = lib.mkIf (hostName == "viktorPC") {
    "Documents".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/SSD_S/Documents";
    "Pictures".source =  config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/SSD_S/Pictures";
    "Downloads".source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/SSD_S/Downloads";
    "Videos".source =    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/SSD_S/Videos";
    "Music".source =     config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/HDD_X/Music";
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = hostName != "viktorPC"; # on viktorPC home.file manages these as symlinks

    documents = "${config.home.homeDirectory}/Documents";
    download  = "${config.home.homeDirectory}/Downloads";
    music     = "${config.home.homeDirectory}/Music";
    pictures  = "${config.home.homeDirectory}/Pictures";
    videos    = "${config.home.homeDirectory}/Videos";

    extraConfig = {
      XDG_SCREENSHOTS_DIR = "${config.home.homeDirectory}/Pictures/Screenshots";
    };
  };
}
