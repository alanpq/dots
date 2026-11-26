{inputs, ...}: {
  flake.modules.nixos.system-laptop = {
    imports = with inputs.self.modules.nixos; [
      system-cli
      desktop
      watt
      greetd

      pipewire

      firefox

      theme

      quickshell

      niri

      thunar
    ];

    services.upower.enable = true;
  };

  flake.modules.hjem.system-laptop = {
    pkgs,
    lib,
    ...
  }: let
    # Saves the backlight level, then dims to 10% unless already dimmer; resume restores the saved level.
    # Always saves (setting the current level when already dim) so resume never restores a stale level.
    dim = pkgs.writeShellApplication {
      name = "idle-dim";
      runtimeInputs = [pkgs.brightnessctl pkgs.coreutils];
      text = ''
        current=$(brightnessctl -m -c backlight info | cut -d, -f4 | tr -d %)
        brightnessctl -q -c backlight -s set "$((current < 10 ? current : 10))%"
      '';
    };
  in {
    imports = with inputs.self.modules.hjem; [
      system-cli
      desktop

      theme
      vicinae

      quickshell
      swayidle

      niri
      niri-laptop
    ];

    # Ahead of the 300s autolock (desktop.locker.idleTimeout) as a warning.
    desktop.idle.timeouts = [
      {
        timeout = 270;
        command = lib.getExe dim;
        resume = "${lib.getExe pkgs.brightnessctl} -q -c backlight -r";
      }
    ];
  };
}
