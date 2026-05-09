# dotfiles

Personal dotfiles managed with [GNU Stow](https://www.gnu.org/software/stow/).

## Structure

Each tool/app is its own folder. Stow mirrors the folder's contents into `$HOME` as symlinks.

```
dotfiles/
└── claude/
    └── .claude/
        ├── settings.json
        ├── settings.local.json
        └── statusline-command.sh
```

## Setup on a new machine

```bash
# 1. Install stow
apt install stow        # Debian/Ubuntu
brew install stow       # macOS

# 2. Clone the repo
git clone git@github.com:MaxAnderberg/dotfiles.git ~/.dotfiles

# 3. Stow the configs you want
cd ~/.dotfiles
stow claude
stow zsh        # if available
```

## Adding a new config

```bash
# Example: adding zsh
mkdir -p ~/.dotfiles/zsh
cp ~/.zshrc ~/.dotfiles/zsh/.zshrc
cd ~/.dotfiles && stow zsh

# Commit and push
git add -A && git commit -m "Add zsh config"
git push
```

## Syncing changes across servers

```bash
# After editing any dotfile (edits go directly to ~/.dotfiles via symlink)
cd ~/.dotfiles && git add -A && git commit -m "Update X" && git push

# On other servers
cd ~/.dotfiles && git pull
```

## Removing a config

```bash
stow -D claude   # removes symlinks, leaves ~/.dotfiles intact
```
