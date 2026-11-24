{inputs, ...}: {
  flake.modules.nixos.system-desktop = {
    imports = with inputs.self.modules.nixos; [
      system-cli
      desktop
      greetd

      pipewire

      firefox
      steam

      theme

      quickshell

      niri

      thunar
    ];
  };

  flake.modules.hjem.system-desktop = {
    imports = with inputs.self.modules.hjem; [
      system-cli
      desktop

      theme
      vicinae

      quickshell
      swayidle

      niri
    ];
  };
}
