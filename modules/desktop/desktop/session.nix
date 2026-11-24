{lib, ...}: {
  flake.modules.nixos.desktop = {
    options.desktop.session.command = lib.mkOption {
      type = lib.types.str;
      example = "niri-session";
      description = "Command a display manager runs to start the graphical session.";
    };
  };
}
