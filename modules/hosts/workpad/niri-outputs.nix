{inputs, ...}: {
  flake.modules.nixos.workpad.hjem.users.alan.rum.desktops.niri = inputs.self.lib.niriOutputs (place: self: {
    "DP-7" = {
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
    "DP-8" =
      place.rightOf "DP-7" {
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
    "eDP-1" =
      place.rightOf "DP-8" {
        width = 2880;
        height = 1800;
        rate = "120";
        position = {
          x = 0;
          y = 0;
        };
      }
      self;
  });
}
