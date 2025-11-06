rm -rf ./nvim
cp -r ~/.dotfiles/nvim/ .
nix-build image.nix && docker load <result
docker push eliahreeves/portable-neovim:latest
