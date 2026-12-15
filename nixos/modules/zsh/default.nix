{ config, pkgs, ... }:

{ 
  programs.starship.enable = true;

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
   	oh-my-zsh = {
    	enable = true;
		  plugins = [
		    "git"
		    "sudo"
		    "colored-man-pages"
		    "extract"
		  ];
		  theme = "";	 
    };

    initContent = "
      export GPG_TTY=$(tty)
	";   

    shellAliases = {
      edithome = "nvim /home/garcia/mysystem/nixos/home.nix";
      rebuild = "cd /home/garcia/mysystem && sudo nixos-rebuild switch --flake .#myNixos";
      config = "nvim /home/garcia/mysystem/nixos/configuration.nix";
		  update = "cd /home/garcia/mysystem && sudo nix flake update && rebuild";
		  nixpkgs = "nvim /home/garcia/mysystem/nixos/modules/packages/default.nix";
      homepkgs = "nvim /home/garcia/mysystem/nixos/modules/home-manager/pkgs.nix";
      v = "nvim";
      gdl = "gallery-dl";
    };
   };
}
