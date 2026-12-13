{
  description = "mangowc wrapped with config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-26.11";

    wrappers.url = "github:nix-community/nix-wrapper-modules";
    wrappers.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = {
    nixpkgs,
    wrappers,
    ...
  }: let
    forAllSystems = nixpkgs.lib.genAttrs [
      "x86_64-linux"
      "aarch64-linux"
    ];
  in {
    packages = forAllSystems (
      system: let
        pkgs = nixpkgs.legacyPackages.${system};
        commonArgs = {inherit pkgs wrappers;};

        rofi = import ./packages/rofi.nix commonArgs;
        swaync = import ./packages/swaync.nix commonArgs;
        hyprlock = import ./packages/hyprlock.nix {inherit pkgs;};
        swayidle = import ./packages/swayidle.nix (commonArgs // {inherit hyprlock;});
        swayosd = import ./packages/swayosd.nix commonArgs;
        quickshell = import ./packages/quickshell.nix (commonArgs // {inherit hyprlock swayosd;});
        awww = import ./packages/awww.nix {inherit pkgs rofi;};
        gtk = pkgs.callPackage ./packages/gtk.nix {inherit rofi;};

        mango = import ./packages/mango.nix (
          commonArgs
          // {
            inherit
              rofi
              swaync
              hyprlock
              swayidle
              swayosd
              quickshell
              awww
              gtk
              ;
          }
        );
      in {
        inherit mango;
        default = mango;

        # Individual wrapped companions also exposed for standalone use/testing
        inherit
          rofi
          swaync
          hyprlock
          swayidle
          swayosd
          quickshell
          awww
          gtk
          ;
      }
    );
  };
}
