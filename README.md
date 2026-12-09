# Ubuntu Developer Shell Setup

Installs a lightweight developer environment on Ubuntu, without database services.

## Included

- Zsh and Oh My Zsh
- Zsh autosuggestions and syntax highlighting
- UV and UVX
- NVM, Node.js LTS and npm
- Basic development packages (Git, curl, wget, Python 3 and build tools)

MongoDB, PostgreSQL and Redis are not installed. Existing database installations are not removed.

## Quick start

Run as your normal login user with sudo access:

```bash
git clone https://github.com/tmahmud7771/ubuntu-server-setup
cd ubuntu-server-setup
bash setup.sh
exec zsh -l
```

The installer backs up an existing .zshrc and manages its own configuration blocks to avoid duplication on repeat runs. Do not source .zshrc from Bash.

## Verify

```zsh
zsh -n ~/.zshrc
uv --version
uvx --version
nvm --version
node --version
npm --version
```

Requires Ubuntu, internet access and sudo privileges.
