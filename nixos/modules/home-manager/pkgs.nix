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
    inputs.nix-gaming.packages.${system}.osu-stable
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
    inputs.goanime-nix.packages.${system}.default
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
    ghostty
# --- Internet ---
    discord
    qbittorrent
    zapfast
    spotifast
    inputs.helium.packages.${system}.default
# --- Code ---
    vscodium
    intellij-idea
    antigravity-ide
  ];
}
