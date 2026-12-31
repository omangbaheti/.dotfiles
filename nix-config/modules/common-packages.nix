{ config, pkgs, stable, inputs, ... }:
let
  python-with-packages = pkgs.python3.withPackages (ps: with ps; [
    numpy
    pandas
    dill
    requests
    matplotlib
    scipy
    # Remove jupyter and jupyterlab - managed by services.jupyter
    seaborn
    xlib
    epc
    orjson
    sexpdata
    six
    inflect
    pyqt6
    pyqt6-sip
    pyqt6-webengine
    qrcode
    python-lsp-server
    watchdog
    ipykernel  # Keep this for the kernel
  ]);
in
{
  nix.settings.experimental-features = ["nix-command" "flakes"];
  nix.settings.auto-optimise-store = true;
  nix.optimise.automatic = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  environment.systemPackages = with pkgs;
    [
      #cli tools
      git
      git-lfs
      lazygit
      zoxide
      fzf
      vim 
      zsh
      oh-my-posh
      tealdeer
      btop
      fd
      eza
      nix-direnv
      yazi
      diff-so-fancy
      fastfetch
      ripgrep
      gpg-tui     
      #LSPs / Compilers / Dev Envs
      #C/C++
      # libvterm
      # libtool
      
      #python 
      python-with-packages
      
      #misc    
      home-manager
      
      #misc     
      coreutils
      sioyek
      # tirith
      android-tools
      sops
      age
      ssh-to-age
      ffmpeg
      proton-pass-cli
      cloudflared     
      openssl
      #for controlling external monitor
      ddcutil
      luminance
      #secure boot
      sbctl
      nvtop
      libva-utils
      inputs.herdr.packages.${pkgs.stdenv.hostPlatform.system}.default
      inputs.pi-bolt.packages.${pkgs.stdenv.hostPlatform.system}.default
      (pkgs.writeShellScriptBin "pi" ''
        case "''${1:-}" in
          install|remove|uninstall|update|list|config|auth|mcp|service|remote-control|doctor|compile|mobile-ui)
            exec ${inputs.pi-bolt.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/pi-bolt "$@"
            ;;
        esac
        if [ "''${HERDR_ENV:-}" = "1" ]; then
          exec ${inputs.pi-bolt.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/pi-bolt --herdr-pi "$@"
        fi
        exec ${inputs.pi-bolt.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/pi-bolt "$@"
      '')
    ];
}
