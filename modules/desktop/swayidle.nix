{lib, ...}: {
  # Runs desktop.idle.timeouts and bridges logind to the configured locker: `loginctl lock-session`
  # emits the session's Lock signal, which swayidle turns into desktop.locker.lockCmd.
  flake.modules.hjem.swayidle = {
    config,
    pkgs,
    ...
  }: let
    # Locks, then holds suspend (swayidle -w waits for this) until the locker reports the screen
    # covered through logind's LockedHint, so the unlocked desktop never shows on resume.
    # Runs lockCmd itself: swayidle blocks on this command, so it can't handle a Lock signal meanwhile.
    # Gives up after 2s so a broken locker can't block sleep.
    lockBeforeSleep = pkgs.writeShellApplication {
      name = "lock-before-sleep";
      runtimeInputs = [pkgs.systemd];
      text = ''
        ${config.desktop.locker.lockCmd}
        for _ in $(seq 20); do
          hint=$(busctl --system get-property org.freedesktop.login1 \
            /org/freedesktop/login1/session/auto org.freedesktop.login1.Session LockedHint)
          [ "$hint" = "b true" ] && exit 0
          sleep 0.1
        done
        echo "session not locked after 2s; sleeping anyway" >&2
      '';
    };

    timeoutArgs = t:
      ["timeout" (toString t.timeout) t.command]
      ++ lib.optionals (t.resume != null) ["resume" t.resume];
  in {
    packages = [pkgs.swayidle];

    systemd.services.swayidle = {
      description = "Idle manager; runs idle timeouts and locks the session on logind lock requests";
      documentation = ["man:swayidle(1)"];
      after = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      bindsTo = ["graphical-session.target"];
      wantedBy = ["graphical-session.target"];
      serviceConfig = {
        Type = "simple";
        ExecStart = lib.escapeShellArgs (
          [(lib.getExe pkgs.swayidle) "-w"]
          ++ lib.concatMap timeoutArgs config.desktop.idle.timeouts
          ++ [
            "lock"
            config.desktop.locker.lockCmd
            "before-sleep"
            (lib.getExe lockBeforeSleep)
          ]
        );
        Restart = "on-failure";
        RestartSec = "2";
        Slice = "session.slice";
      };
    };
  };
}
