{
  flake.modules.nixos.greetd = {
    config,
    lib,
    pkgs,
    ...
  }: let
    inherit (config.desktop.session) command;
    autoLogin = config.services.displayManager.autoLogin;
  in {
    services.greetd = {
      enable = true;
      settings = {
        default_session = {
          command = "${pkgs.tuigreet}/bin/tuigreet --greeting '★·.·´¯`·.·★·.·´¯`·.·★·.·´¯`·.·★·.·´¯`·.·★' --asterisks --remember --time --cmd ${command}";
          user = "greeter";
        };
        # initial_session only runs once per boot; logging out falls back to default_session.
        initial_session = lib.mkIf autoLogin.enable {
          inherit command;
          inherit (autoLogin) user;
        };
      };
    };
  };
}
