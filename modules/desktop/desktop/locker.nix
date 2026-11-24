{lib, ...}: {
  flake.modules.hjem.desktop = {
    config,
    pkgs,
    ...
  }: let
    cfg = config.desktop.locker;
  in {
    options.desktop.locker = {
      lockCmd = lib.mkOption {
        type = lib.types.str;
        example = "swaylock -f";
        description = ''
          Command that locks the session and returns (daemonizes); run when logind asks the session to lock
          (`loginctl lock-session`) and before sleep. The locker should set logind's LockedHint once the screen
          is covered: sleep waits for it.
        '';
      };
      idleTimeout = lib.mkOption {
        type = lib.types.nullOr lib.types.ints.positive;
        default = 300;
        description = "Seconds of inactivity before the session locks; null disables autolock.";
      };
    };

    # Locks through logind, so idle locking takes the same path as `loginctl lock-session`.
    config.desktop.idle.timeouts = lib.optional (cfg.idleTimeout != null) {
      timeout = cfg.idleTimeout;
      command = "${pkgs.systemd}/bin/loginctl lock-session";
    };
  };
}
