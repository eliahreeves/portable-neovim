{pkgs ? import <nixpkgs> {}}: let
  nvimConfig = pkgs.runCommand "nvim-config" {} ''
    mkdir -p "$out/root/.config"
    cp -r ${./nvim} "$out/root/.config/nvim"
  '';
in
  pkgs.dockerTools.buildImage {
    name = "eliahreeves/portable-neovim";
    tag = "latest";

    copyToRoot = pkgs.buildEnv {
      name = "image-contents";
      paths = with pkgs; [
        neovim
        clang
        git
        cacert
        fd
        ripgrep

        busybox
        bash

        tree-sitter
        # nix
        alejandra
        nixd
        # lua
        stylua
        lua-language-server
        # bash
        shfmt
        bash-language-server
        # go
        gopls
        gofumpt
        # python
        ruff
        pyright
        # ts
        vtsls
        eslint
        # rust
        rust-analyzer
        rustfmt
        # include the local nvim config packaged above
        nvimConfig
      ];
    };

    config = {
      Env = [
        "HOME=/root"
        "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
      ];
      WorkingDir = "/root";
      Entrypoint = [
        "${pkgs.neovim}/bin/nvim"
      ];
    };
  }
