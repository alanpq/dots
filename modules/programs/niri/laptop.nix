{
  flake.modules.hjem.niri-laptop = {
    config,
    lib,
    ...
  }: {
    rum.desktops.niri.config = "";

    # niri powers outputs back on by itself on input, so no resume.
    desktop.idle.timeouts = lib.mkIf config.rum.desktops.niri.enable [
      {
        timeout = 330;
        command = "${lib.getExe config.rum.desktops.niri.package} msg action power-off-monitors";
      }
    ];
  };
}
