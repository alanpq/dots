{lib, ...}: let
  inherit (lib) types mkOption;
in {
  flake.modules.hjem.desktop = {
    options.desktop.idle.timeouts = mkOption {
      type = types.listOf (types.submodule {
        options = {
          timeout = mkOption {
            type = types.ints.positive;
            description = "Seconds of inactivity before `command` runs.";
          };
          command = mkOption {
            type = types.str;
            description = "Shell command run once the timeout passes.";
          };
          resume = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "Shell command run on the next activity after `command` ran.";
          };
        };
      });
      default = [];
      description = "Idle actions; any module may add to this list and the idle daemon runs them all.";
    };
  };
}
