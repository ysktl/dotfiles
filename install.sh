#!/usr/bin/env bash

set -euo pipefail

# Distro

source /etc/os-release

echo "Initializing installation...."

if [ "$ID" == "debian" ]; then
  if ! command -v nix >/dev/null 2>&1; then
    sudo apt install -y curl wget unzip gh vim zsh xz-utils libatomic1 make cmake keychain uidmap usbutils dbus-user-session fontconfig
    sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install) --daemon
    echo "Installed nix, Run ./install.sh again after restarting"
    exit 0
  else
    echo "Found nix command, Installing packages..."
    nix-channel --add https://github.com/nix-community/home-manager/archive/master.tar.gz home-manager
    nix-channel --update
    nix-shell '<home-manager>' -A install
    sudo mkdir -p /etc/nix
    echo "experimental-features = nix-command flakes" | sudo tee /etc/nix/nix.conf
    sudo systemctl restart nix-daemon
    cd ~/dotfiles/home/nix && home-manager switch --flake .
    systemctl start dbus --user
    sudo mkdir -p /etc/containers
    echo '{ "default": [ { "type": "insecureAcceptAnything" } ], "transports": {} }' | sudo tee /etc/containers/policy.json
    sudo mount --make-rshared /
    echo 'unqualified-search-registries = ["docker.io"]' | sudo tee /etc/containers/registries.conf
  fi
elif [ "$ID" == "arch" ]; then
  sudo pacman -Syu --noconfirm git github-cli vim zsh base-devel noctalia make cmake fcitx5-im fcitx5-mozc noto-fonts-cjk wl-clipboard luarocks
  if ! command -v paru >/dev/null 2>&1; then
    git clone https://aur.archlinux.org/paru.git
    cd paru && makepkg -si
  fi
  paru -Syu --noconfirm fzf ripgrep neovim lazygit yazi rustup go mise ansible opentofu terraform podman podman-compose podman-tui go-task jujutsu lazyjj
  paru -Syu --noconfirm ghostty tabby orca-ide-bin apparmor openshell-bin zed helium-browser-bin lightpanda-bin agent-browser-bin
elif [ "$ID" == "opensuse-tumbleweed" ]; then
  sudo zypper addrepo https://download.opensuse.org/repositories/home:itachi_re/openSUSE_Tumbleweed/home:itachi_re.repo
  sudo zypper refresh
  sudo zypper install lua51-lpeg git vim gh neovim zsh rustup yazi lazygit ghostty fcitx5-mozc
elif [ "$ID" == "fedora" ]; then
  :
elif [ "$ID" == "void" ]; then
  :
fi

echo "Finished initializing."

# Common

echo "Starting common packages installation..."

# zsh
if ! command -v zsh >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/Giammarco-Ferranti/deja/main/install.sh | sh
  bash -c "$(curl --fail --show-error --silent --location https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh)"
  curl -sS https://starship.rs/install.sh | sh
  chsh -s $(command -v zsh)
  zsh
  exit
fi

rustup default nightly
curl -L --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/cargo-bins/cargo-binstall/main/install-from-binstall-release.sh | bash
curl https://mise.run | sh
# When install failed, run: `mise self-update`
mise use -g node npm bun pnpm yarn viteplus deno uv pkl k9s turbo nub aube

# nvim
if [ ! -d "$HOME/.config/nvim/" ]; then
  git clone https://github.com/ysktl/nvim.git ~/.config/nvim/
fi
echo "ja_JP.UTF-8 UTF-8" | sudo tee /etc/locale.gen

sudo locale-gen
fc-cache -fv
cargo install --locked zellij

# AI
curl -fsSL https://d2lang.com/install.sh | sh -s --
curl -fsSL https://claude.ai/install.sh | bash
curl -fsSL https://chatgpt.com/codex/install.sh | sh
npm install -g @withgraphite/graphite-cli@stable

# LSP, fmt, linter
npm install -g '@tsrx/language-server' js-beautify markdownlint-cli2 prettier @fsouza/prettierd tombi bash-language-server

uv tool install ansible-dev-tools
uv tool install ansible-lint
uv tool install black
uv tool install ruff
uv tool install pylint
uv tool install flake8
uv tool install isort
uv tool install "shandy-sqlfmt[jinjafmt]"
uv tool install sqruff
uv tool install python-lsp-server

go install github.com/cockroachdb/crlfmt@latest
go install github.com/reteps/dockerfmt@latest
go install golang.org/x/tools/cmd/goimports@latest
go install github.com/google/yamlfmt/cmd/yamlfmt@latest
go install golang.org/x/tools/gopls@latest

cargo install stylua
cargo install --locked --git https://github.com/Feel-ix-343/markdown-oxide.git markdown-oxide

mise use -g aqua:LuaLS/lua-language-server

# Nerd fonts

fonts_list=("Go-Mono" "Hack" "JetbrainsMono")
select font_name in "${fonts_list[@]}" "Quit";
  do
    if [ "$(command -v curl)" ]; then
      if [ -n "$font_name" ]; then
        echo "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$font_name.zip"
        curl -OL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$font_name.zip"
        echo "creating fonts folder: ${HOME}/.fonts"
        mkdir -p  "$HOME/.fonts"
        echo "unzip the $font_name.zip"
        unzip "$font_name.zip" -d "$HOME/.fonts/$font_name/"
        fc-cache -fv
      fi
    else
      echo "curl command not found."
      exit 127
    fi
  done

echo "All installation completed."
exit 0

