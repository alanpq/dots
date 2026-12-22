{
  flake.modules.nixos.tmux = {pkgs, ...}: {
    programs.tmux = {
      enable = true;

      keyMode = "vi";
      shortcut = "Space";
      baseIndex = 1;
      newSession = true; # create new session when attaching and none exist

      plugins = with pkgs.tmuxPlugins; [
        sensible
        yank
        minimal-tmux-status
      ];
    };
  };
}
