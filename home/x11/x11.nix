{ hostName, config, ... }:

{

  # Generic X server resources not owned by any specific program module.
  xresources.properties = {
    "Xft.dpi" = {
      viktorGPD = 200;
    }.${hostName} or 100;
  };
}
