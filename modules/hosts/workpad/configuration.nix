{
  inputs,
  lib,
  ...
}: let
  hostname = "workpad";
in {
  flake.modules.nixos.${hostname} = {pkgs, ...}: {
    imports = with inputs.self.modules.nixos; [
      system-laptop
      systemd-boot
      wireless
      # bluetooth

      nix-ld

      fingerprint

      clamav
      secureframe-agent
    ];

    # keep timezone imperative for travel
    # TODO: maybe make all laptop timezones imperative
    time.timeZone = lib.mkForce null;

    environment.systemPackages = [pkgs.wpa_supplicant_gui];

    hardware = {
      graphics = {
        enable = true;
      };
    };

    # The Arrow Lake iGPU's SLPC governor ramps clocks too slowly for short
    # compositor animations at 2880x1800@120, dropping frames behind translucent
    # (blurred) windows. On AC, floor the render GT at 1400 MHz; on battery,
    # return it to its hardware minimum (RPn). Only gt0 (render) is touched:
    # gt1 (media) tops out at 1200 MHz and rejects the value.
    services.udev.extraRules = let
      setGpuMinFreq = pkgs.writeShellScript "set-gpu-min-freq" ''
        read -r online < /sys/class/power_supply/AC/online || exit 0
        for gt in /sys/class/drm/card*/gt/gt0; do
          [ -w "$gt/rps_min_freq_mhz" ] || continue
          if [ "$online" = 1 ]; then
            echo 1400 > "$gt/rps_min_freq_mhz"
          else
            read -r rpn < "$gt/rps_RPn_freq_mhz" && echo "$rpn" > "$gt/rps_min_freq_mhz"
          fi
        done
      '';
    in ''
      SUBSYSTEM=="power_supply", KERNEL=="AC", RUN+="${setGpuMinFreq}"
      SUBSYSTEM=="drm", KERNEL=="card[0-9]*", ACTION=="add", RUN+="${setGpuMinFreq}"
    '';

    networking = {
      hostName = "${hostname}";
      useDHCP = lib.mkDefault true;
      dhcpcd.IPv6rs = false;
    };

    system.stateVersion = lib.mkForce "24.05";

    nixpkgs.overlays = [
      (
        final: prev: {
          intel-ocl = prev.intel-ocl.overrideAttrs (oldAttrs: {
            # Update version to match the new release
            version = "5.0-63503"; # Same version, but you might want to change if different

            src = prev.fetchzip {
              # New URL from GitHub releases
              urls = [
                "https://github.com/gnull/intel-ocl/releases/download/5.0-63503/SRB5.0_linux64.zip"
              ];
              # IMPORTANT: Replace with the actual SHA256 after downloading
              sha256 = "sha256-4qaX7wTqxKSrRWeQv1Zrs6eTT0fKJ6g9QBFocugwd2E=";
              stripRoot = false;
            };
          });
        }
      )
    ];
  };
}
