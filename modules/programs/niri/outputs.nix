{lib, ...}: {
  flake.modules.hjem.niri = {osConfig, ...}: {
    rum.desktops.niri.config = lib.concatStringsSep "\n" (lib.mapAttrsToList (
      output: cfg: ''
        output "${output}" {
            mode "${toString cfg.width}x${toString cfg.height}@${toString cfg.rate}"
            position x=${toString cfg.position.x} y=${toString cfg.position.y}
            transform "${cfg.transform}"
            ${lib.optionalString (builtins.elem cfg.transform ["90" "270"]) ''
              layout {
                main-axis "vertical"
                default-column-width { proportion 0.5; }
              }
            ''}
        }
      ''
    ) osConfig.desktop.outputs);
  };
}
