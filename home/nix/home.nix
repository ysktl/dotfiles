{ config, pkgs, ...}:

{
  
  home.username = "ysktl";
  home.homeDirectory = "/home/ysktl";

  home.packages = with pkgs; [
    wget
    gawk
    fzf
    ripgrep
    neovim
    lazygit
    yazi
    rustup
    go
    mise
    openssh
    ansible
    opentofu
    terraform
    podman
    podman-compose
    podman-tui
    go-task
    nerd-fonts.go-mono
    nerd-fonts.hack
    jujutsu
    libclang
    cmake
    cmake-lint
    cmake-format
    pgformatter
    luarocks
    grok-build
  ];
  
  home.stateVersion = "26.11";
  programs.home-manager.enable = true;
} 
