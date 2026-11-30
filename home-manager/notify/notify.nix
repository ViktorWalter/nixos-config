{ pkgs, ... }:
{
  systemd.user.services.xfce4-notifyd = {
    Unit = {
      Description = "XFCE notifications service";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "dbus";
      BusName = "org.freedesktop.Notifications";
      ExecStart = "${pkgs.xfce4-notifyd}/lib/xfce4/notifyd/xfce4-notifyd";
      # Not wrapped by nixpkgs: without librsvg's loader the SVG icons of the theme can't be rendered
      Environment = [
        "GDK_PIXBUF_MODULE_FILE=${pkgs.librsvg}/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache"
      ];
      Restart = "on-failure";
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };
}
