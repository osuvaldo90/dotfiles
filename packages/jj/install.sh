#!/usr/bin/env zsh
set -eu
set -o pipefail

script_dir=$(dirname "$(readlink -f "$0")")

# --------------------------
# Jujutsu (jj) install (skip if present)
# --------------------------
if command -v jj >/dev/null 2>&1; then
  echo "jj already installed"
else
  echo "installing jujutsu (jj)"

  OS=$(uname -s)
  if [[ "$OS" == "Darwin" ]]; then
    brew install jj
  else
    # Read the tag from the releases/latest redirect. The GitHub API has a low
    # rate limit for requests without a token and returns 403 when it is hit.
    JJ_VERSION="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/jj-vcs/jj/releases/latest | sed 's#.*/tag/##')"
    if [[ -z "$JJ_VERSION" || "$JJ_VERSION" == http* ]]; then
      echo "could not find latest jj version" >&2
      exit 1
    fi
    tmpdir=$(mktemp -d)
    curl -fSL "https://github.com/jj-vcs/jj/releases/download/${JJ_VERSION}/jj-${JJ_VERSION}-x86_64-unknown-linux-musl.tar.gz" -o "$tmpdir/jj.tar.gz"
    tar -xzf "$tmpdir/jj.tar.gz" -C "$tmpdir"
    install -d "$HOME/.local/bin"
    install "$tmpdir/jj" "$HOME/.local/bin/jj"
    rm -rf "$tmpdir"
  fi
fi

# --------------------------
# Create main jj config so `jj config set --user ...` saves to this file instead
# of the linked dotfiles.toml
# --------------------------
jj_main_config="$HOME/.config/jj/config.toml"
mkdir -p "$(dirname "$jj_main_config")"
touch "$jj_main_config"

# --------------------------
# Link shared jj config into conf.d (keeps user config.toml untouched)
# --------------------------
jj_confd="$HOME/.config/jj/conf.d"
mkdir -p "$jj_confd"
ln -sf "$script_dir/config.toml" "$jj_confd/dotfiles.toml"
echo "linked jj config to $jj_confd/dotfiles.toml"

# --------------------------
# spaceship-jj prompt section (clone or update)
# --------------------------
ZSH_CUSTOM=${ZSH_CUSTOM:-"$HOME/.oh-my-zsh/custom"}
spaceship_jj_dir="$ZSH_CUSTOM/plugins/spaceship-jj"
if [[ -d "$spaceship_jj_dir/.git" ]]; then
  echo "updating spaceship-jj"
  git -C "$spaceship_jj_dir" fetch --depth=1 origin && git -C "$spaceship_jj_dir" reset --hard FETCH_HEAD || true
else
  echo "cloning spaceship-jj"
  git clone https://github.com/lucean/spaceship-jj.git "$spaceship_jj_dir" --depth=1 || true
fi
