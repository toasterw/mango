{
  pkgs,
  wrappers,
  hyprlock,
  swayosd,
}:
wrappers.wrappers.quickshell.wrap {
  inherit pkgs;
  configDir = ../quickshell;
  runtimePkgs = [
    {
      data = hyprlock;
      prefix = true;
    }
    {
      data = swayosd;
      prefix = true;
    }
    pkgs.bash
    pkgs.brightnessctl
    pkgs.coreutils
    pkgs.ddcutil
    pkgs.gawk
    pkgs.gnused
    pkgs.kitty
    pkgs.mangowc
    pkgs.networkmanager
    pkgs.pwvucontrol
  ];
}
