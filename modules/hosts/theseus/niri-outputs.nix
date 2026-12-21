{inputs, ...}: {
  flake.modules.nixos.theseus.hjem.users.alan.rum.desktops.niri =
    inputs.self.lib.niriOutputs (place: self: {
      "DP-6" = {
        width = 1920;
        height = 1080;
        rate = "144.001";
        transform = "90";
        extra = ''
          layout {
            main-axis "vertical"
            default-column-width { proportion 0.5; }
          }
        '';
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
