#!/usr/bin/env bash
set -e
set -o pipefail

# Run as your normal login user, not with sudo.
if [ "$(id -u)" -eq 0 ]; then
    echo "Run this script as your normal user (without sudo)." >&2
    exit 1
fi

sudo -v
while true; do sudo -n true || exit; sleep 60; done 2>/dev/null &
sudo_keepalive=$!
trap 'kill "$sudo_keepalive" 2>/dev/null || true' EXIT

echo "[1/5] Installing base packages..."
sudo apt update
sudo apt install -y curl wget git ca-certificates build-essential python3 zsh

ZSHRC="$HOME/.zshrc"
if [ -f "$ZSHRC" ]; then
    cp -p "$ZSHRC" "$(mktemp "$ZSHRC.backup.XXXXXX")"
fi

echo "[2/5] Installing Oh My Zsh..."
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh | \
        RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh
fi
if [ ! -f "$ZSHRC" ]; then
    cp "$HOME/.oh-my-zsh/templates/zshrc.zsh-template" "$ZSHRC"
fi

echo "[3/5] Installing Zsh plugins..."
custom_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
mkdir -p "$custom_dir/plugins"
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    if [ ! -d "$custom_dir/plugins/$plugin" ]; then
        git clone "https://github.com/zsh-users/$plugin.git" "$custom_dir/plugins/$plugin"
    fi
done

echo "[4/5] Installing UV and UVX..."
curl -fsSL https://astral.sh/uv/install.sh | UV_NO_MODIFY_PATH=1 sh

echo "[5/5] Installing NVM and Node.js LTS..."
export NVM_DIR="${NVM_DIR:-${XDG_CONFIG_HOME:+$XDG_CONFIG_HOME/nvm}}"
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
mkdir -p "$NVM_DIR"
curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.4/install.sh | PROFILE=/dev/null bash
. "$NVM_DIR/nvm.sh"
nvm install --lts
nvm alias default 'lts/*'

# Update the user configuration without accumulating duplicate managed blocks.
python3 - "$ZSHRC" "$custom_dir" "$NVM_DIR" <<'PY'
import pathlib
import re
import shlex
import subprocess
import sys
import tempfile
import os

p = pathlib.Path(sys.argv[1])
custom_dir, nvm_dir = sys.argv[2:]
s = p.read_text()
for name in ("ubuntu-server-setup plugins", "ubuntu-server-setup tools", "ubuntu-server-setup"):
    s = re.sub(
        r"(?ms)^# BEGIN " + re.escape(name) + r"\n.*?^# END " +
        re.escape(name) + r"[ \t]*\n?", "", s
    )
s = re.sub(
    r'(?m)^[ \t]*eval "\$\((?:uv generate-shell-completion zsh|uvx --generate-shell-completion zsh)\)"[ \t]*\n?',
    "", s
)
plugins = '''# BEGIN ubuntu-server-setup plugins
export ZSH_CUSTOM=''' + shlex.quote(custom_dir) + '''
typeset -aU plugins
plugins+=(zsh-autosuggestions zsh-syntax-highlighting)
# END ubuntu-server-setup plugins
'''
source = re.search(r'(?m)^[ \t]*(?:source|\.)[ \t]+[^\n]*oh-my-zsh\.sh[^\n]*$', s)
if source:
    s = s[:source.start()] + plugins + s[source.start():]
else:
    s = s.rstrip() + '\n\nexport ZSH="$HOME/.oh-my-zsh"\n' + plugins + 'source "$ZSH/oh-my-zsh.sh"\n'

tools = '''# BEGIN ubuntu-server-setup tools
typeset -U path PATH
path=("$HOME/.local/bin" $path)
export PATH
export NVM_DIR=''' + shlex.quote(nvm_dir) + '''
if [[ -s "$NVM_DIR/nvm.sh" ]] && ! typeset -f nvm >/dev/null; then
    source "$NVM_DIR/nvm.sh"
fi
if (( $+commands[uv] )); then
    eval "$(uv generate-shell-completion zsh)"
fi
if (( $+commands[uvx] )); then
    eval "$(uvx --generate-shell-completion zsh)"
fi
# END ubuntu-server-setup tools
'''
s = s.rstrip() + '\n\n' + tools
# Validate before replacing the existing configuration.
with tempfile.NamedTemporaryFile(mode="w", dir=p.parent, delete=False) as f:
    f.write(s)
    candidate = pathlib.Path(f.name)
try:
    subprocess.run(["zsh", "-n", str(candidate)], check=True)
    candidate.chmod(p.stat().st_mode & 0o777)
    os.replace(candidate, p.resolve())
finally:
    candidate.unlink(missing_ok=True)
PY

if [ "$(getent passwd "$(id -un)" | cut -d: -f7)" != "$(command -v zsh)" ]; then
    sudo chsh -s "$(command -v zsh)" "$(id -un)"
fi

echo "Setup complete: Zsh, Oh My Zsh, plugins, UV, UVX, NVM and Node.js LTS."
echo "Start your new shell with: exec zsh -l"
