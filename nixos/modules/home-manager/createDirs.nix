{config, lib, ...}:

let
  inherit (config.home) homeDirectory;
  link = config.lib.file.mkOutOfStoreSymlink;
  dots = "${homeDirectory}/mysystem/.config";

  linked = [
    "cava"
    "fastfetch"
    "hypr"
    "kitty"
    "nvim-rust"
    "nvim-theme"
    "quickshell"
  ];
in 
{
  xdg = {
    userDirs = {
      enable = true;
      createDirectories = true;
      setSessionVariables = false;

      templates = null;
      publicShare = null;

      desktop = homeDirectory;
      download = "${homeDirectory}/dl";
      documents = "${homeDirectory}/docs";
      pictures = "${homeDirectory}/pics";
      videos = "${homeDirectory}/vids";
      projects = "${homeDirectory}/docs/code";
    };
    configFile = {
      "user-dirs.locale".text = "en_US";
 }    // lib.genAttrs linked (name: { source = link "${dots}/${name}"; });
  };
}
