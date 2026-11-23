{
  flake.modules.hjem.vicinae = {
    pkgs,
    lib,
    config,
    ...
  }: let
    scriptDir = ./scripts;

    deps = {
      "change-timezone.sh" = [pkgs.libnotify];
      "keyboard-layout.sh" = [config.desktop.keyboardLayout.cli];
    };

    interpreterFor = name:
      pkgs.writeShellScript "vicinae-${name}-interp" ''
        export PATH=${lib.makeBinPath (deps.${name} or [])}''${PATH:+:$PATH}
        exec ${lib.getExe pkgs.bash} "$@"
      '';

    wrap = name: let
      lines = lib.splitString "\n" (builtins.readFile (scriptDir + "/${name}"));
      body =
        if lib.hasPrefix "#!" (lib.head lines)
        then lib.tail lines
        else lines;
    in
      lib.concatStringsSep "\n" (["#!${interpreterFor name}"] ++ body);

    scripts =
      lib.attrNames
      (lib.filterAttrs (_: t: t == "regular") (builtins.readDir scriptDir));
  in {
    xdg.data.files = lib.listToAttrs (map
      (name:
        lib.nameValuePair "vicinae/scripts/${name}" {
          text = wrap name;
        })
      scripts);
  };
}
