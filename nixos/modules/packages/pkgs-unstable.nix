{ inputs, pkgs, ... }:

{
  #nixpkgs.overlays = [ (import ./wl-clicker-overlay.nix) ];

  environment.systemPackages = with pkgs; [
  rbw
  libmtp
  mesa
  mesa-demos
  awww
  wireguard-tools
  proton-vpn
  mpv
  kitty
  pywal
  imagemagickBig
  nwg-look
  wget
  git
  flatpak
  protontricks
  gparted
  bluez
  bluez-tools
  logmein-hamachi
  bottles
  glib
  gtk3
  gobject-introspection
  easyeffects
  ffmpeg
  sbctl
  wl-clicker
  luciole
  ];
}
