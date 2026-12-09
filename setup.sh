#!/bin/bash

# =========================================
# Ultimate Ubuntu Dev Setup
# ZSH + OhMyZSH + UV + NVM + Node LTS
# MongoDB + Redis
# =========================================

clear

echo "========================================="
echo " Ubuntu Ultimate Dev Environment Setup"
echo "========================================="
echo ""

# Ask sudo password once
sudo -v

# Keep sudo alive
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# -----------------------------------------
# System Update
# -----------------------------------------
echo ""
echo "[1/8] Updating system..."
sudo apt update && sudo apt upgrade -y

# -----------------------------------------
# Install Base Packages
# -----------------------------------------
echo ""
echo "[2/8] Installing dependencies..."

sudo apt install -y \
curl \
wget \
git \
gnupg \
build-essential \
python3 \
ca-certificates \
software-properties-common \
apt-transport-https \
zsh \
redis-server

# -----------------------------------------
# Install Oh My Zsh
# -----------------------------------------
echo ""
echo "[3/8] Installing Oh My Zsh..."

if [ ! -d "$HOME/.oh-my-zsh" ]; then
RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

# -----------------------------------------
# Install ZSH Plugins
# -----------------------------------------
echo ""
echo "[4/8] Installing ZSH plugins..."

git clone https://github.com/zsh-users/zsh-autosuggestions \
${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions 2>/dev/null

git clone https://github.com/zsh-users/zsh-syntax-highlighting.git \
${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting 2>/dev/null

# Update plugins without discarding existing entries
ZSHRC="$HOME/.zshrc"
if [ ! -f "$ZSHRC" ]; then
    cp "$HOME/.oh-my-zsh/templates/zshrc.zsh-template" "$ZSHRC" || exit 1
fi
cp -p "$ZSHRC" "$ZSHRC.backup.$(date +%Y%m%d%H%M%S)"
python3 - "$ZSHRC" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
def add_plugins(m):
    plugins = m.group(1).split()
    for plugin in ("zsh-autosuggestions", "zsh-syntax-highlighting"):
        if plugin not in plugins:
            plugins.append(plugin)
    return "plugins=(" + " ".join(plugins) + ")"
s, count = re.subn(r"(?m)^[ \t]*plugins=\(([^)]*)\)", add_plugins, s, count=1)
if not count:
    s = re.sub(r'(?m)^([ \t]*source .*oh-my-zsh\.sh.*)

# Set ZSH default shell
chsh -s $(which zsh)

# -----------------------------------------
# Install UV
# -----------------------------------------
echo ""
echo "[5/8] Installing UV..."

curl -LsSf https://astral.sh/uv/install.sh | sh



# -----------------------------------------
# Install NVM + Node.js LTS
# -----------------------------------------
echo ""
echo "[6/8] Installing NVM + Node.js LTS..."

curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.4/install.sh | PROFILE=/dev/null bash

export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"

[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

nvm install --lts
nvm use --lts
nvm alias default 'lts/*'

# Install one managed Zsh configuration block, replacing old UV lines.
python3 - "$ZSHRC" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
s = re.sub(r"(?ms)^# BEGIN ubuntu-server-setup\n.*?^# END ubuntu-server-setup\n?", "", s)
s = re.sub(r'(?m)^eval "\$\((?:uv generate-shell-completion zsh|uvx --generate-shell-completion zsh)\)"[ \t]*\n?', "", s)
block = r'''# BEGIN ubuntu-server-setup
export PATH="$HOME/.local/bin:$PATH"
if command -v uv >/dev/null 2>&1; then
    eval "$(uv generate-shell-completion zsh)"
fi
if command -v uvx >/dev/null 2>&1; then
    eval "$(uvx --generate-shell-completion zsh)"
fi
export NVM_DIR="${NVM_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/nvm}"
if [ ! -s "$NVM_DIR/nvm.sh" ] && [ -s "$HOME/.nvm/nvm.sh" ]; then
    export NVM_DIR="$HOME/.nvm"
fi
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
# END ubuntu-server-setup'''
p.write_text(s.rstrip() + "\n\n" + block + "\n")
PY
zsh -n "$ZSHRC" || exit 1

# -----------------------------------------
# Install MongoDB
# -----------------------------------------
echo ""
echo "[7/8] Installing MongoDB..."

UBUNTU_VERSION=$(lsb_release -rs)

curl -fsSL https://pgp.mongodb.com/server-8.0.asc | \
sudo gpg -o /usr/share/keyrings/mongodb-server-8.0.gpg \
--dearmor

if [[ "$UBUNTU_VERSION" == "24.04" ]]; then
    DISTRO="noble"
elif [[ "$UBUNTU_VERSION" == "22.04" ]]; then
    DISTRO="jammy"
elif [[ "$UBUNTU_VERSION" == "20.04" ]]; then
    DISTRO="focal"
else
    echo "Unsupported Ubuntu version"
    exit 1
fi

echo "deb [ arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-8.0.gpg ] https://repo.mongodb.org/apt/ubuntu $DISTRO/mongodb-org/8.0 multiverse" | \
sudo tee /etc/apt/sources.list.d/mongodb-org-8.0.list

sudo apt update
sudo apt install -y mongodb-org

sudo systemctl daemon-reload
sudo systemctl enable mongod
sudo systemctl start mongod

# -----------------------------------------
# Start Redis
# -----------------------------------------
echo ""
echo "[8/8] Starting Redis..."

sudo systemctl enable redis-server
sudo systemctl start redis-server

# -----------------------------------------
# Finished
# -----------------------------------------

clear

echo "========================================="
echo " Setup Complete Successfully!"
echo "========================================="
echo ""

echo "Installed:"
echo "✔ ZSH"
echo "✔ Oh My Zsh"
echo "✔ ZSH Autosuggestions"
echo "✔ ZSH Syntax Highlighting"
echo "✔ UV Package Manager"
echo "✔ NVM"
echo "✔ Node.js LTS"
echo "✔ MongoDB 8"
echo "✔ Redis"
echo ""

echo "MongoDB Status:"
sudo systemctl is-active mongod

echo ""
echo "Redis Status:"
sudo systemctl is-active redis-server

echo ""
echo "Run these after restart:"
echo "exec zsh -l"

echo ""
echo "Mongo Shell:"
echo "mongosh"

echo ""
echo "Redis CLI:"
echo "redis-cli"

echo ""
echo "Restart terminal now."
,
               r'plugins=(git zsh-autosuggestions zsh-syntax-highlighting)\n\1', s, count=1)
p.write_text(s)
PY

# Set ZSH default shell
chsh -s $(which zsh)

# -----------------------------------------
# Install UV
# -----------------------------------------
echo ""
echo "[5/8] Installing UV..."

curl -LsSf https://astral.sh/uv/install.sh | sh

echo 'eval "$(uv generate-shell-completion zsh)"' >> ~/.zshrc
echo 'eval "$(uvx --generate-shell-completion zsh)"' >> ~/.zshrc

# -----------------------------------------
# Install NVM + Node.js LTS
# -----------------------------------------
echo ""
echo "[6/8] Installing NVM + Node.js LTS..."

curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.4/install.sh | bash

export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"

[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

nvm install --lts
nvm use --lts
nvm alias default lts/*

# -----------------------------------------
# Install MongoDB
# -----------------------------------------
echo ""
echo "[7/8] Installing MongoDB..."

UBUNTU_VERSION=$(lsb_release -rs)

curl -fsSL https://pgp.mongodb.com/server-8.0.asc | \
sudo gpg -o /usr/share/keyrings/mongodb-server-8.0.gpg \
--dearmor

if [[ "$UBUNTU_VERSION" == "24.04" ]]; then
    DISTRO="noble"
elif [[ "$UBUNTU_VERSION" == "22.04" ]]; then
    DISTRO="jammy"
elif [[ "$UBUNTU_VERSION" == "20.04" ]]; then
    DISTRO="focal"
else
    echo "Unsupported Ubuntu version"
    exit 1
fi

echo "deb [ arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-8.0.gpg ] https://repo.mongodb.org/apt/ubuntu $DISTRO/mongodb-org/8.0 multiverse" | \
sudo tee /etc/apt/sources.list.d/mongodb-org-8.0.list

sudo apt update
sudo apt install -y mongodb-org

sudo systemctl daemon-reload
sudo systemctl enable mongod
sudo systemctl start mongod

# -----------------------------------------
# Start Redis
# -----------------------------------------
echo ""
echo "[8/8] Starting Redis..."

sudo systemctl enable redis-server
sudo systemctl start redis-server

# -----------------------------------------
# Finished
# -----------------------------------------

clear

echo "========================================="
echo " Setup Complete Successfully!"
echo "========================================="
echo ""

echo "Installed:"
echo "✔ ZSH"
echo "✔ Oh My Zsh"
echo "✔ ZSH Autosuggestions"
echo "✔ ZSH Syntax Highlighting"
echo "✔ UV Package Manager"
echo "✔ NVM"
echo "✔ Node.js LTS"
echo "✔ MongoDB 8"
echo "✔ Redis"
echo ""

echo "MongoDB Status:"
sudo systemctl is-active mongod

echo ""
echo "Redis Status:"
sudo systemctl is-active redis-server

echo ""
echo "Run these after restart:"
echo "source ~/.zshrc"

echo ""
echo "Mongo Shell:"
echo "mongosh"

echo ""
echo "Redis CLI:"
echo "redis-cli"

echo ""
echo "Restart terminal now."
