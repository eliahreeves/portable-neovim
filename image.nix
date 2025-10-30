{pkgs ? import <nixpkgs> {}}: let
  nvimConfig =
    pkgs.runCommand "local-nvim-config" {
      src = ./nvim;
    } ''
      mkdir -p $out/root/.config
      cp -r $src $out/root/.config/nvim
    '';
in
  pkgs.dockerTools.buildImage {
    name = "portable-neovim";
    tag = "latest";

    copyToRoot = pkgs.buildEnv {
      name = "image-contents";
      paths = with pkgs; [
        nvimConfig
        neovim
        clang
        git
        cacert
        fd
        ripgrep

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
        basedpyright
        # ts
        vtsls
        eslint
        # rust
        rust-analyzer
        rustfmt
      ];
    };

    config = {
      Env = [
        "HOME=/root"
        "SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
      ];
      WorkingDir = "/project";
      Entrypoint = [
        "${pkgs.neovim}/bin/nvim"
      ];
    };
  }
