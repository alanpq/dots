{
  flake.modules.nixos.sysstat = {pkgs, ...}: {
    services.sysstat = {
      enable = true;
    };
    environment.systemPackages = [pkgs.sysstat];
  };
}
