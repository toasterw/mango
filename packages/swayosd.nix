{
  pkgs,
  wrappers,
}:
wrappers.lib.evalPackage {
  inherit pkgs;
  imports = [wrappers.lib.modules.default];
  package = pkgs.swayosd;
  binName = "swayosd-server";
  exePath = "bin/swayosd-server";
  flags = {
    "--config" = ../swayosd/config.toml;
    "--style" = ../swayosd/style.css;
  };
  wrapperVariants."swayosd-client" = {
    mirror = false;
    exePath = "bin/swayosd-client";
    flags = {
      "--config" = ../swayosd/config.toml;
    };
  };
}
