{lib, ...}: {
  flake.lib.outputs = makeOutputs: let
    realWidth = monitor:
      if builtins.elem (monitor.transform or "normal") ["90" "270"]
      then monitor.height
      else monitor.width;
    place = let
      defaultMonitor = {
        position = {
          x = 0;
          y = 0;
        };
        transform = "normal";
        rate = 60;
      };
      mkPlacer = f: output: monitor: self:
        monitor
        // {
          position = f (defaultMonitor // self.${output}) (defaultMonitor // monitor);
        };
    in {
      leftOf = mkPlacer (self: other: {
        x = self.position.x - realWidth other + other.position.x;
        y = other.position.y + self.position.y;
      });
      rightOf = mkPlacer (self: other: {
        x = self.position.x + realWidth self + other.position.x;
        y = other.position.y + self.position.y;
      });
    };
  in
    lib.fix (makeOutputs place);

  flake.modules.nixos.desktop.options.desktop.outputs = lib.mkOption {
    default = {};
    description = "Display outputs and their compositor-independent layout.";
    type = lib.types.attrsOf (lib.types.submodule {
      options = {
        width = lib.mkOption {type = lib.types.int;};
        height = lib.mkOption {type = lib.types.int;};
        rate = lib.mkOption {
          type = lib.types.either lib.types.str lib.types.int;
          default = 60;
        };
        transform = lib.mkOption {
          type = lib.types.str;
          default = "normal";
        };
        position = {
          x = lib.mkOption {
            type = lib.types.int;
            default = 0;
          };
          y = lib.mkOption {
            type = lib.types.int;
            default = 0;
          };
        };
        primary = lib.mkOption {
          type = lib.types.bool;
          default = false;
        };
      };
    });
  };
}
