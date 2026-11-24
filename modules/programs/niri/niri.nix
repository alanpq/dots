{inputs, ...}: {
  flake-file.inputs = {
    biri = {
      url = "github:barrulus/biri";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  flake.modules.nixos.niri = {pkgs, ...}: {
    imports = with inputs.self.modules.nixos; [
      awww
    ];
    environment.systemPackages = with pkgs; [
      wl-clipboard
      wtype
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
      xwayland-satellite

      grim
      slurp
      swappy
      # wf-recorder
      brightnessctl

      gnome-themes-extra
    ];

    programs.niri = {
      enable = true;
      package = inputs.biri.packages.${pkgs.stdenv.hostPlatform.system}.default;
    };
    desktop.session.command = "niri-session";
    security.polkit.enable = true;
    services.gnome.gnome-keyring.enable = true;

    xdg.portal.config = {
      common = {
        default = [
          "gtk"
          "gnome"
        ];
      };
    };

    environment.sessionVariables = {
      NIXOS_OZONE_WL = "1";
    };
  };
  flake.modules.hjem.niri = {
    osConfig,
    config,
    pkgs,
    lib,
    ...
  }: let
    cfg = osConfig;

    # TODO: improve monitor/output abstraction
    # named workspaces for easier output mapping
    output-workspaces = builtins.concatStringsSep "\n" (lib.mapAttrsToList (name: output: ''
        workspace "${name}" {
            open-on-output "${output}"
        }
      '') {
        main = "DVI-D-1";
        alt = "DP-6";
      });
  in {
    rum.desktops.niri = {
      enable = true;
      spawn-at-startup = with cfg.programs.steam; lib.optionals enable [["${package}/bin/steam" "-silent"]];
      config =
        output-workspaces
        + lib.concatMapStringsSep "\n" builtins.readFile [
          ./config.kdl
          ./rules.kdl
        ];
    };

    desktop.keyboardLayout = lib.mkIf config.rum.desktops.niri.enable (let
      niri = lib.getExe config.rum.desktops.niri.package;
      jq = lib.getExe pkgs.jq;
      mk = name: text: pkgs.writeShellApplication {inherit name text;};
    in {
      list = mk "niri-kbd-list" "${niri} msg --json keyboard-layouts | ${jq} -r '.names[]'";
      current = mk "niri-kbd-current" "${niri} msg --json keyboard-layouts | ${jq} -r '.current_idx'";
      set = mk "niri-kbd-set" ''${niri} msg action switch-layout "$1"'';
    });

    # niri powers outputs back on by itself on input, so no resume.
    desktop.idle.timeouts = lib.mkIf config.rum.desktops.niri.enable [
      {
        timeout = 330;
        command = "${lib.getExe config.rum.desktops.niri.package} msg action power-off-monitors";
      }
    ];
  };
}
