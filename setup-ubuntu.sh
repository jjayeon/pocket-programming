#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOSTNAME_LABEL="${1:-minibox}"

echo "==> 1. Installing OpenSSH, Mosh, tmux, locales, and keyring tools via apt..."
sudo apt-get update
sudo apt-get install -y openssh-server mosh tmux locales curl ca-certificates gnupg

echo "==> 2. Generating en_US.UTF-8 locale and updating /etc/default/locale..."
sudo locale-gen en_US.UTF-8
sudo update-locale LANG=en_US.UTF-8
echo "    Updated system default locale to LANG=en_US.UTF-8."

echo "==> 3. Enabling and restarting OpenSSH server (ssh.service)..."
sudo systemctl enable --now ssh
sudo systemctl restart ssh
echo "    Enabled and restarted ssh.service so UTF-8 locale is active."

echo "==> 4. Configuring ~/.ssh directory and authorized_keys permissions..."
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
touch "$HOME/.ssh/authorized_keys"
chmod 600 "$HOME/.ssh/authorized_keys"
echo "    Ensured $HOME/.ssh (700) and $HOME/.ssh/authorized_keys (600) exist."

echo "==> 5. Validating and symlinking dotfiles/tmux.conf -> ~/.tmux.conf..."
if [ ! -f "$REPO_ROOT/dotfiles/tmux.conf" ]; then
    echo "ERROR: Missing $REPO_ROOT/dotfiles/tmux.conf — aborting to avoid creating a broken symlink." >&2
    exit 1
fi
if [ -f "$HOME/.tmux.conf" ] && [ ! -L "$HOME/.tmux.conf" ]; then
    TMUX_BACKUP="$HOME/.tmux.conf.bak.$(date +%s)"
    echo "    Existing ~/.tmux.conf found -> Backing up previous version to: $TMUX_BACKUP"
    mv "$HOME/.tmux.conf" "$TMUX_BACKUP"
fi
ln -sfn "$REPO_ROOT/dotfiles/tmux.conf" "$HOME/.tmux.conf"
echo "    Symlinked $HOME/.tmux.conf -> $REPO_ROOT/dotfiles/tmux.conf"

if [ -f "$REPO_ROOT/dotfiles/init.el" ]; then
    echo "==> 5b. Validating and symlinking dotfiles/init.el -> ~/.emacs.d/init.el..."
    mkdir -p "$HOME/.emacs.d"
    if [ -f "$HOME/.emacs.d/init.el" ] && [ ! -L "$HOME/.emacs.d/init.el" ]; then
        EMACS_BACKUP="$HOME/.emacs.d/init.el.bak.$(date +%s)"
        echo "    Existing ~/.emacs.d/init.el found -> Backing up previous version to: $EMACS_BACKUP"
        mv "$HOME/.emacs.d/init.el" "$EMACS_BACKUP"
    fi
    ln -sfn "$REPO_ROOT/dotfiles/init.el" "$HOME/.emacs.d/init.el"
    echo "    Symlinked $HOME/.emacs.d/init.el -> $REPO_ROOT/dotfiles/init.el"
fi

echo "==> 6. Configuring Tailscale signed APT repository and installing tailscale..."
if ! command -v tailscale >/dev/null 2>&1; then
    . /etc/os-release
    sudo mkdir -p --mode=0755 /usr/share/keyrings
    echo "    Writing Tailscale GPG keyring to /usr/share/keyrings/tailscale-archive-keyring.gpg..."
    curl -fsSL "https://pkgs.tailscale.com/stable/ubuntu/${VERSION_CODENAME}.noarmor.gpg" \
        | sudo tee /usr/share/keyrings/tailscale-archive-keyring.gpg >/dev/null
    echo "    Writing Tailscale APT source list to /etc/apt/sources.list.d/tailscale.list..."
    curl -fsSL "https://pkgs.tailscale.com/stable/ubuntu/${VERSION_CODENAME}.tailscale-keyring.list" \
        | sudo tee /etc/apt/sources.list.d/tailscale.list >/dev/null
    sudo apt-get update
    sudo apt-get install -y tailscale
else
    echo "    Tailscale is already installed; skipping repository setup."
fi
sudo systemctl enable --now tailscaled
echo "    Enabled and started tailscaled.service."

echo ""
echo "Setup complete! Next steps:"
echo "  1. Run: sudo tailscale up --hostname=$HOSTNAME_LABEL"
echo "  2. Authenticate via the printed URL and disable key expiry in the Tailscale admin console."
echo "  3. Append your iPhone's public SSH key to ~/.ssh/authorized_keys"
