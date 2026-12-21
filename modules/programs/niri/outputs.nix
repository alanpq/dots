{lib, ...}: {
  flake.lib.niriOutputs = makeOutputs: let
      realWidth = monitor: (
        if (builtins.elem (monitor.transform or "n") ["90" "270"])
        then monitor.height
        else monitor.width
      );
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
            position =
              f (defaultMonitor
                // self.${
                  output
                })
              (
                defaultMonitor // monitor
              );
          };
      in {
        leftOf = mkPlacer (
          self: other: {
            x = self.position.x - realWidth other + other.position.x;
            y = other.position.y + self.position.y;
          }
        );
        rightOf = mkPlacer (
          self: other: {
            x = self.position.x + realWidth self + other.position.x;
            y = other.position.y + self.position.y;
          }
        );
      };

      outputs = lib.fix (makeOutputs place);
    in {
      config = lib.strings.concatStringsSep "\n" (lib.mapAttrsToList (
          output: cfg: let
            pos =
              cfg.position or {
                x = 0;
                y = 0;
              };
          in ''
            output "${output}" {
                mode "${toString cfg.width}x${toString cfg.height}@${(cfg.rate or "60")}"
                position x=${toString pos.x} y=${toString pos.y}
                transform "${cfg.transform or "normal"}"
                ${cfg.extra or ""}
            }
          ''
        )
        outputs);
    };
}
