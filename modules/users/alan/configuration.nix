{inputs, ...}: let
  username = "alan";
in {
  flake.modules.nixos."${username}" = {
    pkgs,
    config,
    ...
  }: let
    ifTheyExist = groups: builtins.filter (group: builtins.hasAttr group config.users.groups) groups;
  in {
    imports = with inputs.self.modules.nixos; [
    ];

    users.mutableUsers = false;

    # shared across hosts; decrypted before users are created
    sops.secrets."${username}-password" = {
      sopsFile = ./secrets.yaml;
      key = "password";
      neededForUsers = true;
    };

    users.users."${username}" = {
      isNormalUser = true;
      name = "${username}";
      shell = pkgs.zsh;

      hashedPasswordFile = config.sops.secrets."${username}-password".path;
      # bootstrap fallback: only applied when the user is first created (fresh install
      # whose host key isn't a sops recipient yet); ignored on every later activation
      initialPassword = "temp";

      extraGroups =
        ["wheel"]
        ++ ifTheyExist [
          "video"
          "audio"

          "uinput"
          "networkmanager"
          "minecraft"
          "wpa_supplicant"
          "wireshark"
          "i2c"
          "mysql"
          "docker"
          "podman"
          "git"
          "libvirtd"
          "deluge"
        ];

      subGidRanges = [
        {
          count = 65536;
          startGid = 100000;
        }
      ];
      subUidRanges = [
        {
          count = 65536;
          startUid = 100000;
        }
      ];
    };

    hjem.users."${username}" = {
      imports = [
        inputs.self.modules.hjem."${username}"
      ];
    };

    services.displayManager.autoLogin = {
      enable = true;
      user = username;
    };

    programs.zsh.enable = true;
  };
}
