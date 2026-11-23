{lib, ...}: let
  inherit (lib) mkOption types getExe;
in {
  flake.modules.hjem.desktop = {
    config,
    pkgs,
    ...
  }: let
    cfg = config.desktop.keyboardLayout;
  in {
    options.desktop = {
      keyboardLayout = {
        list = mkOption {
          type = types.nullOr types.package;
          default = null;
          description = "Prints configured layout names, one per line, in index order.";
        };
        current = mkOption {
          type = types.nullOr types.package;
          default = null;
          description = "Prints the 0-based index of the active layout.";
        };
        set = mkOption {
          type = types.nullOr types.package;
          default = null;
          description = "Activates the layout at the 0-based index given as $1.";
        };

        cli = mkOption {
          type = types.nullOr types.package;
          readOnly = true;
          description = "`kbd-layout list|current|set <idx>`, backed by the implementation above.";
          default =
            if cfg.list == null || cfg.current == null || cfg.set == null
            then null
            else
              (pkgs.writeShellApplication {
                name = "kbd-layout";
                text = ''
                  case "''${1:-}" in
                    list)    exec ${getExe cfg.list} ;;
                    current) exec ${getExe cfg.current} ;;
                    set)     shift; exec ${getExe cfg.set} "$@" ;;
                    *)       echo "usage: kbd-layout list|current|set <index>" >&2; exit 1 ;;
                  esac
                '';
              });
        };
      };
    };
    config = lib.mkIf (cfg.cli != null) {
      packages = [cfg.cli];
    };
  };
}
