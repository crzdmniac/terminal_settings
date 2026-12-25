# Terminal Settings

Modern, zero-Ansible Zsh environment installer for Debian/Ubuntu (including Ubuntu 24.04), Fedora/RHEL (`dnf`), and macOS.

## What's Included
- **Shell & Framework:** `zsh` + **Oh My Zsh** with command auto-correction (`ENABLE_CORRECTION="true"`), hyphen-insensitive tab completion, and shared/deduplicated 50k-line history.
- **Prompt:** **[Starship](https://starship.rs)** (`files/starship.toml`) — fast Rust prompt with SSH `user@host` highlighting, Git status, Docker context, and command duration. *(A [Nerd Font](https://www.nerdfonts.com) is recommended in your local terminal app for icons.)*
- **Plugins:** `git`, `docker`, `docker-compose`, `sudo` (`Esc` twice prepends `sudo`), `extract`, `zsh-autosuggestions`, and `zsh-syntax-highlighting` (installed cleanly under `~/.oh-my-zsh/custom/plugins/`).
- **CLI Tools:** `fastfetch` (via `dnf` on Fedora, or auto-installed from the official GitHub `.deb` on Ubuntu 24.04), `fzf` (`Ctrl+R` fuzzy history search), `btop`, `bat` (aliased from `batcat` on Ubuntu), `htop`, `curl`, and `git`.

## Quick Install (Idempotent — Safe to Re-Run)

```bash
curl -fsSL https://raw.githubusercontent.com/crzdmniac/terminal_settings/main/install.sh | bash
```

Then start a new login session or run:
```bash
exec zsh -l
```

## Customization
- Put machine-specific aliases or exports in `~/.zshrc.local` (automatically sourced, never overwritten by `install.sh`).
- Edit `~/.config/starship.toml` to tweak the prompt layout.
