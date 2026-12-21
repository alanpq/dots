{inputs, ...}: {
  flake.modules.nixos.theseus.desktop.outputs =
    inputs.self.lib.outputs (place: self: {
      "DP-6" = {
        width = 1920;
        height = 1080;
        rate = "144.001";
        transform = "90";
      };
      "DP-5" =
        place.rightOf "DP-6" {
          width = 1920;
          height = 1080;
          rate = "144.001";
          position = {
            x = 0;
            y = 520;
          };
          primary = true;
        }
        self;
    });
}
