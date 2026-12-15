{ inputs, pkgs, ...}:

{
  imports = [
    #inputs.zapfast.homeManagerModules.default
    inputs.zen-browser.homeModules.default
  ];

  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
    nativeMessagingHosts = [ pkgs.pywalfox-native ];
  };

  home.packages = with pkgs; [
# --- Games ---
    inputs.nix-gaming.packages.${pkgs.stdenv.hostPlatform.system}.osu-stable
    hydralauncher
    pcsx2
    ryubing
    gamescope
    lsfg-vk
    lsfg-vk-ui
    vulkan-tools
    mangohud
    heroic
    prismlauncher
# --- Cli ---
    tree
    pipes-rs
    gallery-dl
    pinentry-tty
    fastfetch
    cava
    tty-clock
    btop
    github-copilot-cli
# --- Media ---
    ani-cli
    vlc
    mpv
# --- Other ---
    appimage-run
    gnupg
    matugen
    wlr-randr
    ncdu
# --- Internet ---
    discord
    qbittorrent
    zapfast
    spotifast
# --- Code ---
    vscodium
    intellij-idea
    antigravity-ide
  ];

  xdg.desktopEntries.DiscordPhoenix = {
    name = "Discord Phoenix";
    exec = "/home/garcia/appimage/DiscordDevelopment";
    icon = "/home/garcia/mysystem/.config/fastfetch/Spike.jpg";
    terminal = false;
    categories = [ "Network" ];
  };
}
