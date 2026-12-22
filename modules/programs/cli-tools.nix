{inputs, ...}: let
  genericPackages = {pkgs, ...}: {
    environment.systemPackages = with pkgs; [
      git
      git-lfs
      git-absorb
      lazygit

      libnotify

      eza
      bat
      local.imp
      (
        pkgs.writeShellScriptBin "bell" ''
          ${pkgs.pipewire}/bin/pw-play --volume 0.5 ${../../notification.wav}
        ''
      )
    ];
  };
in {
  flake.modules.nixos.cli-tools = {
    imports = with inputs.self.modules.nixos; [
      genericPackages
      nix-index
      neovim

      tmux

      gnupg
    ];

    environment.shellAliases = {
      cat = "bat --paging never";
      ip = "ip -color";
      l = "exa -lah";
      la = "exa -la";
      ls = "exa";
      tree = "exa -T";
    };
  };
  flake.modules.hjem.cli-tools = {
    imports = with inputs.self.modules.hjem; [
      zsh
      alacritty
      starship
    ];

    rum.programs = {
      fzf = {
        enable = true;
        integrations.zsh.enable = true;
      };
      direnv = {
        enable = true;
        integrations = {
          zsh.enable = true;
        };
        settings = {
          global = {
            log_format = builtins.fromJSON ''"\u001B[2mdirenv: %s\u001B[0m" '';
            hide_env_diff = true;
          };
        };
      };
    };
  };
}
