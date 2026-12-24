#!/usr/bin/env bash

set -euo pipefail

# Distro

# shellcheck source=/dev/null
source /etc/os-release

echo "Initializing installation...."

if [ "$ID" == "debian" ]; then
  if ! command -v nix >/dev/null 2>&1; then
    sudo apt install -y curl wget unzip vim zsh xz-utils libatomic1 make cmake keychain uidmap usbutils dbus-user-session fontconfig
    # gh install
    (type -p wget >/dev/null || (sudo apt update && sudo apt install wget -y)) \
	&& sudo mkdir -p -m 755 /etc/apt/keyrings \
	&& out=$(mktemp) && wget -nv -O$out https://cli.github.com/packages/githubcli-archive-keyring.gpg \
	&& cat $out | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null \
	&& sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
	&& sudo mkdir -p -m 755 /etc/apt/sources.list.d \
	&& echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null \
	&& sudo apt update \
	&& sudo apt install gh -y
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
  # rust conflicts with rustup, and --noconfirm answers "no" to removing it, which aborts the install.
  if [ "$(pacman -Qq rust 2>/dev/null)" == "rust" ]; then
    sudo pacman -Rdd --noconfirm rust
  fi
  # libatomic: required by mise's prebuilt node binary.
  sudo pacman -Syu --noconfirm git github-cli vim zsh base-devel noctalia make cmake fcitx5-im fcitx5-mozc noto-fonts-cjk wl-clipboard luarocks rustup libatomic
  # Building paru needs cargo, which rustup only provides once a toolchain is set.
  rustup default nightly
  if ! command -v paru >/dev/null 2>&1; then
    paru_build_dir="$(mktemp -d)"
    git clone https://aur.archlinux.org/paru.git "$paru_build_dir/paru"
    (cd "$paru_build_dir/paru" && makepkg -si --noconfirm)
    rm -rf "$paru_build_dir"
  fi
  paru -Syu --noconfirm fzf ripgrep neovim lazygit yazi go mise ansible opentofu terraform podman podman-compose podman-tui go-task jujutsu lazyjj
  paru -Syu --noconfirm ghostty tabby orca-ide-bin apparmor openshell-bin zed zen-browser-bin lightpanda-bin agent-browser-bin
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
# The distro step above already installs zsh itself, so guard each piece on its own.
if [ ! -x "$HOME/.local/bin/deja" ]; then
  curl -fsSL https://raw.githubusercontent.com/Giammarco-Ferranti/deja/main/install.sh | sh
fi
if [ ! -f "$HOME/.local/share/zinit/zinit.git/zinit.zsh" ]; then
  # NO_EDIT: chezmoi manages .zshrc, which already loads zinit.
  NO_EDIT=1 NO_TUTORIAL=1 bash -c "$(curl --fail --show-error --silent --location https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh)"
fi
if ! command -v starship >/dev/null 2>&1; then
  curl -fsSL https://starship.rs/install.sh | sh -s -- -y
fi
login_shell="$(getent passwd "$(id -un)" | cut -d: -f7)"
if [ "${login_shell##*/}" != "zsh" ]; then
  sudo chsh -s "$(command -v zsh)" "$(id -un)"
fi

rustup default nightly
curl -L --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/cargo-bins/cargo-binstall/main/install-from-binstall-release.sh | bash
curl https://mise.run | sh
# When install failed, run: `mise self-update`
mise use -g node npm bun pnpm yarn viteplus deno uv pkl k9s turbo nub aube
# This script never activates mise, so put its shims on PATH for the npm/uv calls below.
export PATH="$HOME/.local/share/mise/shims:$PATH"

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
curl -fsSL https://antigravity.google/cli/install.sh | bash
curl -fsSL https://pi.dev/install.sh | sh
npm install snyk -g

# LSP, fmt, linter
npm i -g @github/copilot-language-server @agentclientprotocol/claude-agent-acp js-beautify markdownlint-cli2 prettier @fsouza/prettierd tombi bash-language-server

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

fonts_list=("Go-Mono" "Hack" "JetBrainsMono")
font_dir="${HOME}/.fonts"
work_dir="$(mktemp -d)"

# スクリプト終了時（正常終了・エラー・中断時）に作業ディレクトリを削除
cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

mkdir -p "$font_dir"

for font_name in "${fonts_list[@]}"; do
  zip_url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${font_name}.zip"
  zip_path="${work_dir}/${font_name}.zip"
  dest_dir="${font_dir}/${font_name}"

  echo "Downloading: $zip_url"
  curl -fL "$zip_url" -o "$zip_path"

  echo "Unzipping $font_name.zip to $dest_dir"
  mkdir -p "$dest_dir"
  unzip -qo "$zip_path" -d "$dest_dir"
done

echo "Updating font cache..."
fc-cache -fv

echo "All installation completed. Log in again to start using zsh."
exit 0

