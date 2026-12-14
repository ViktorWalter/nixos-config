{ pkgs, ros-pkgs, ... }:
let
  jazzy = ros-pkgs.rosPackages.jazzy;
  
  # The merged ROS env used for ros2/rviz2/etc. Also the source of the
  # PYTHONPATH that rclpy-importing scripts need.
  rosEnv = jazzy.buildEnv {
    paths = [
      jazzy.ros-core
        jazzy.rviz2
        jazzy.rqt-common-plugins
        jazzy.tf2-tools
        ros-pkgs.python3Packages.pyqt5 # Without this, rqt plugins (e.g. rqt_image_view) fail
  
        #MRS stuff:
        ros-pkgs.mrsCustomPkgs.mrs_uav_system
        #ros-pkgs.mrsCustomPkgs.mrs_uav_px4_api
        ros-pkgs.mrsCustomPkgs.mrs_uav_deployment
        ros-pkgs.mrsCustomPkgs.mrs_multirotor_simulator_plugins
    ];
  };
  
  # address `#!/usr/bin/env python3`
  mrsShellAdditions = pkgs.runCommand "mrs-uav-shell-additions-wrapped"
  { nativeBuildInputs = [ pkgs.makeWrapper ]; }
  ''
  mkdir -p "$out/bin"
  cp -r ${ros-pkgs.mrsCustomPkgs."mrs-uav-shell-additions"}/bin/. "$out/bin/"
  chmod -R u+w "$out/bin"
  for f in "$out"/bin/*; do
                       wrapProgram "$f" \
                       --prefix PYTHONPATH : "$(echo ${rosEnv}/lib/python3.*/site-packages)" \
  --prefix PATH : "${rosEnv}/bin"
  done
  '';

  # To suppress tmuxinator vs tmux version mismatch warning:
  tmuxinatorWrapped = pkgs.writeShellScriptBin "tmuxinator" ''
    if [ "''${1:-}" = "start" ] || [ "''${1:-}" = "s" ]; then
      shift
      exec ${pkgs.tmuxinator}/bin/tmuxinator start --suppress-tmux-version-warning "$@"
    else
      exec ${pkgs.tmuxinator}/bin/tmuxinator "$@"
    fi
  '';
in
{
# Binary cache. Without it, ROS packages compile locally for hours.
  nix.settings = {
    substituters = [ "https://ros.cachix.org" "https://ctu-mrs.cachix.org" ];
    trusted-public-keys = [
      "ros.cachix.org-1:dSyZxI8geDCJrwgvCOHDoAfOm5sV1wCPjBkKL+38Rvo="
        "ctu-mrs.cachix.org-1:dnw2ixFgGHfTb4bE1MWQTetAUJe9zqKUOBlrTjDuDMI="
    ];
    extra-substituters = [ "https://attic.iid.ciirc.cvut.cz/ros" ];
    extra-trusted-public-keys = [ "ros:JR95vUYsShSqfA1VTYoFt1Nz6uXasm5QrcOsGry9f6Q=" ];
  };

  environment.etc."ctu-mrs/tmux.conf".source =
    "${ros-pkgs.mrsCustomPkgs."mrs-uav-shell-additions"}/package/etc/ctu-mrs/tmux.conf";

  environment.systemPackages = [
    rosEnv
    tmuxinatorWrapped
    mrsShellAdditions
  ];
}
