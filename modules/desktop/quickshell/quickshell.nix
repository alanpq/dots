{inputs, ...}: {
  # PAM services for the lockscreen's PamContexts (Lock.qml). They run in parallel and either unlocks;
  # keep them single-factor, or pam_fprintd (default when fprintd is enabled) blocks the password stack.
  flake.modules.nixos.quickshell = {
    config,
    lib,
    ...
  }: {
    security.pam.services = {
      quickshell.fprintAuth = false;
      quickshell-fingerprint = lib.mkIf config.services.fprintd.enable {
        unixAuth = false;
        fprintAuth = true;
      };
    };
  };

  flake.modules.hjem.quickshell = {
    pkgs,
    osConfig,
    lib,
    ...
  }: let
    quickshell = inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default;

    # Retarget the virtual outputs without disturbing monitor taps. Passive links
    # let idle sinks suspend; PipeWire configuration still selects the boot target.
    volRoute = pkgs.writeShellApplication {
      name = "quickshell-vol-route";
      runtimeInputs = [pkgs.pipewire pkgs.gawk];
      text = ''
        target="''${1:?usage: quickshell-vol-route SINK_NODE_NAME}"
        pw-link -I -l | awk '
          /\|->/ { if (keep && $NF ~ /:playback_(FL|FR)$/) print $1; next }
          /\|<-/ { next }
          { split($2, a, ":"); n = a[1];
            keep = (n == "music_output_playback" || n == "chat_output_playback" || n == "default_output_playback") }
        ' | while read -r id; do
          pw-link -d "$id" || true
        done
        for n in music_output_playback chat_output_playback default_output_playback; do
          pw-link -P "$n" "$target" || true
        done
      '';
    };

    palette = osConfig.theme.colors;
    inherit (osConfig.theme) fonts;

    # Some base16 schemes have mostly gray accents; rank their hex colors by saturation.
    hexDigit = c:
      {
        "0" = 0;
        "1" = 1;
        "2" = 2;
        "3" = 3;
        "4" = 4;
        "5" = 5;
        "6" = 6;
        "7" = 7;
        "8" = 8;
        "9" = 9;
        "a" = 10;
        "b" = 11;
        "c" = 12;
        "d" = 13;
        "e" = 14;
        "f" = 15;
      }
      .${
        c
      };
    channel = key: off: let
      h = lib.toLower (lib.removePrefix "#" palette.${key});
    in
      hexDigit (builtins.substring off 1 h) * 16 + hexDigit (builtins.substring (off + 1) 1 h);
    accentKeys = ["base08" "base09" "base0A" "base0B" "base0C" "base0D" "base0E" "base0F"];
    saturation = key: let
      r = channel key 0;
      g = channel key 2;
      b = channel key 4;
      maxc = lib.max r (lib.max g b);
      minc = lib.min r (lib.min g b);
      sum = maxc + minc; # 2*lightness on the 0-510 scale
    in
      if maxc == minc
      then 0.0
      else
        (maxc - minc)
        * 1.0
        / (
          if sum <= 255
          then sum
          else 510 - sum
        );
    ranked = lib.sort (a: b: a.sat > b.sat) (map (k: {
        key = k;
        sat = saturation k;
      })
      accentKeys);
    accentKey = (builtins.elemAt ranked 0).key;
    accentAltKey = (builtins.elemAt ranked 1).key;

    baseKeys = [
      "base00"
      "base01"
      "base02"
      "base03"
      "base04"
      "base05"
      "base06"
      "base07"
      "base08"
      "base09"
      "base0A"
      "base0B"
      "base0C"
      "base0D"
      "base0E"
      "base0F"
    ];
    baseProps = lib.concatMapStringsSep "\n" (k: ''readonly property color ${k}: "${palette.${k}}";'') baseKeys;

    # Generated from the theme module; edit the palette/fonts in modules/desktop/theme, not here.
    themeQml = ''
      pragma Singleton
      import Quickshell
      import QtQuick

      // Auto-generated from the theme module (base16 scheme + fonts). Do not edit by hand.
      Singleton {
          ${baseProps}

          // Semantic aliases following base16 conventions.
          readonly property color background: base00;
          readonly property color surface: base01;
          readonly property color selection: base02;
          readonly property color muted: base03;
          readonly property color foreground: base05;
          // accent/accentAlt are the two most saturated palette slots (scheme-agnostic).
          readonly property color accent: ${accentKey};
          readonly property color accentAlt: ${accentAltKey};
          readonly property color red: base08;
          readonly property color orange: base09;
          readonly property color yellow: base0A;
          readonly property color green: base0B;
          readonly property color cyan: base0C;
          readonly property color blue: base0D;
          readonly property color magenta: base0E;

          readonly property string fontFamily: "${fonts.sansSerif.name}";
          readonly property string monoFamily: "${fonts.monospace.name}";
          readonly property int fontSize: ${toString fonts.sizes.desktop};
      }
    '';

    calendarFetch = pkgs.writeShellApplication {
      name = "quickshell-calendar";
      runtimeInputs = [pkgs.gcalcli pkgs.python3];
      text = ''exec python3 ${./calendar-fetch.py} "$@"'';
    };
  in {
    packages = [quickshell volRoute calendarFetch pkgs.gcalcli];

    xdg.config.files = {
      # `quickshell -c config` loads shell.qml here; Theme is generated below.
      "quickshell/config/shell.qml".source = ./config/shell.qml;
      "quickshell/config/qmldir".source = ./config/qmldir;
      "quickshell/config/Bar.qml".source = ./config/Bar.qml;
      "quickshell/config/Calendar.qml".source = ./config/Calendar.qml;
      "quickshell/config/CalendarAgenda.qml".source = ./config/CalendarAgenda.qml;
      "quickshell/config/CalendarEventDetail.qml".source = ./config/CalendarEventDetail.qml;
      "quickshell/config/Section.qml".source = ./config/Section.qml;
      "quickshell/config/Tray.qml".source = ./config/Tray.qml;
      "quickshell/config/Media.qml".source = ./config/Media.qml;
      "quickshell/config/Battery.qml".source = ./config/Battery.qml;
      "quickshell/config/Button.qml".source = ./config/Button.qml;
      "quickshell/config/Brightness.qml".source = ./config/Brightness.qml;
      "quickshell/config/Volume.qml".source = ./config/Volume.qml;
      "quickshell/config/VolumeControls.qml".source = ./config/VolumeControls.qml;
      "quickshell/config/OutputSelector.qml".source = ./config/OutputSelector.qml;
      "quickshell/config/VolumeSlider.qml".source = ./config/VolumeSlider.qml;
      "quickshell/config/Popup.qml".source = ./config/Popup.qml;
      "quickshell/config/MenuView.qml".source = ./config/MenuView.qml;
      "quickshell/config/Notifications.qml".source = ./config/Notifications.qml;
      "quickshell/config/Lock.qml".source = ./config/Lock.qml;
      "quickshell/config/Style.qml".source = ./config/Style.qml;
      "quickshell/config/Theme.qml".text = themeQml;
    };

    systemd.services.quickshell = {
      description = "Quickshell desktop shell";
      documentation = ["https://quickshell.org"];
      after = ["graphical-session.target"];
      partOf = ["graphical-session.target"];
      bindsTo = ["graphical-session.target"];
      wantedBy = ["graphical-session.target"];
      # The service PATH excludes the hjem profile, so expose both helpers (and busctl for Lock.qml).
      path = [volRoute calendarFetch pkgs.systemd];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${quickshell}/bin/quickshell -c config";
        Restart = "on-failure";
        RestartSec = "2";
        Slice = "session.slice";
      };
    };

    desktop.locker.lockCmd = "${quickshell}/bin/quickshell -c config ipc call lock lock";
  };
}
