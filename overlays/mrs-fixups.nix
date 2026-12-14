final: prev: {
  mrsCustomPkgs = prev.mrsCustomPkgs // {
    # NOTE: mrs_rviz_plugins' package.xml declares qt6-base-dev, but
    # nix-ros-overlay's rviz_common/rviz2 (still Qt5 as of ROS2 Jazzy)
    # already provides everything it actually needs transitively - it
    # builds fine as-is. Forcing qt6.qtbase in here caused a hard build
    # failure ("mismatched Qt dependencies": qtbase-6.x vs qtbase-5.x),
    # since CMake then saw two incompatible major Qt versions linked
    # together. The 'qt6-base-dev not found' warning is therefore
    # harmless upstream noise, not a real missing dependency - leave it
    # unresolved.

    mrs_uav_managers = prev.mrsCustomPkgs.mrs_uav_managers.overrideAttrs (old: {
      propagatedBuildInputs = (old.propagatedBuildInputs or []) ++ [ final.python3Packages.uvicorn ];
    });
  };
}
