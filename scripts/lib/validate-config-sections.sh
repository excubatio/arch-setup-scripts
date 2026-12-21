#!/usr/bin/env bash
# Shared config validation sections used by validate-config*.sh.
# Sourcing scripts are expected to source validate-common.sh first.

validate_config_dotfiles() {
    section 'Dotfiles'
    check_clone_path dotfiles-nvim "$HOME/.config/nvim"
    check_clone_path dotfiles-fastfetch "$HOME/.config/fastfetch"
    check_clone_path dotfiles-btop "$HOME/.config/btop"
    check_clone_path dotfiles-zellij "$HOME/.config/zellij"
    check_clone_path dotfiles-tmux "$HOME/.config/tmux"
    check_clone_path dotfiles-oh-my-posh "$HOME/.config/oh-my-posh"
    check_clone_path dotfiles-zsh "$HOME/.config/zsh"
    check_clone_path dotfiles-zsh-arch "$HOME/.config/zsh/arch.zsh"
    check_path dotfiles-ghostty-entry "$HOME/.config/ghostty/config"
    check_clone_path dotfiles-ghostty-themes "$HOME/.config/ghostty/themes"
    if grep -q "config/ghostty/base.conf" "$HOME/.config/ghostty/config" 2>/dev/null; then
        pass dotfiles-ghostty-includes 'entry config-file-includes the clone base'
    else
        fail dotfiles-ghostty-includes 'expected config-file base.conf in ~/.config/ghostty/config'
    fi
    check_clone_path dotfiles-opencode-agents "$HOME/.config/opencode/AGENTS.md"
    check_clone_path dotfiles-opencode-commands "$HOME/.config/opencode/commands"
    check_clone_path dotfiles-opencode-jsonc "$HOME/.config/opencode/opencode.jsonc"
    check_clone_path dotfiles-opencode-skills "$HOME/.config/opencode/skills"
    check_clone_path dotfiles-opencode-cli "$HOME/.config/opencode/cli.json"
    check_clone_path zshrc "$HOME/.zshrc"
    check_clone_path zshenv "$HOME/.zshenv"
    check_clone_path vimrc "$HOME/.vimrc"
}

validate_config_package_cooldowns() {
    section 'Package cooldowns'
    check_clone_path npmrc-link "$HOME/.npmrc"
    check_clone_path cargo-config-link "$HOME/.cargo/config.toml"
    check_file_contains npm-cooldown "$HOME/.npmrc" 'min-release-age=7'
    check_file_contains cargo-cooldown "$HOME/.cargo/config.toml" 'global-min-publish-age = "7 days"'
    check_file_contains pip-cooldown "$HOME/.config/pip/pip.conf" 'uploaded-prior-to'
    check_file_contains uv-cooldown "$HOME/.config/uv/uv.toml" 'exclude-newer'
}

validate_config_tmux() {
    section 'Tmux'
    check_path tmux-tpm "$HOME/.tmux/plugins/tpm/tpm"
    check_path tmux-plugin-resurrect "$HOME/.tmux/plugins/tmux-resurrect"
    check_path tmux-plugin-continuum "$HOME/.tmux/plugins/tmux-continuum"
    check_clone_path tmux-config "$HOME/.config/tmux/tmux.conf"
    if [[ -e "$HOME/.tmux.conf" ]]; then
        fail tmux-shim-retired "$HOME/.tmux.conf should not exist"
    else
        pass tmux-shim-retired 'tmux reads ~/.config/tmux/tmux.conf'
    fi
}

validate_config_home() {
    section 'Home layout'
    check_path screenshots-dir "$HOME/Pictures/Screenshots"
    check_path projects-personal "$HOME/Projects/personal"
    check_path hacking-dir "$HOME/Hacking"
}

validate_config_git() {
    section 'Git'
    credential_helper="/usr/bin/git-credential-libsecret"
    check_path git-credential-libsecret "$credential_helper"
    # ~/.gitconfig is the shared gitconfig symlinked into the dotfiles clone
    # (manifest link entry); per-machine values live in ~/.gitconfig.local,
    # written with `git config -f` by config/dev/gitconfig.sh.
    check_clone_path gitconfig "$HOME/.gitconfig"
    # Literal tilde: grep -F matches the include line verbatim.
    # shellcheck disable=SC2088
    check_file_contains gitconfig-local-include "$HOME/.gitconfig" '~/.gitconfig.local'
    check_path gitconfig-local "$HOME/.gitconfig.local"
    if git config --global --includes --get credential.helper 2>/dev/null | grep -Fq "$credential_helper"; then
        pass git-credential-helper 'ready for next commit (name and PAT at push)'
    else
        fail git-credential-helper "git config --global credential.helper $credential_helper"
    fi
    # Scoped reads ignore include.* directives unless --includes is passed;
    # the per-machine values live in ~/.gitconfig.local.
    if git config --global --includes --get core.hooksPath >/dev/null 2>&1; then
        pass git-hooks-path "$(git config --global --includes --get core.hooksPath)"
    else
        fail git-hooks-path 'git config --global core.hooksPath'
    fi
    # Signing config (config/dev/gitconfig.sh): a fresh machine gets a
    # placeholder signing key and unsigned commits until the per-machine
    # GPG key is created. The failure mode to catch is commit.gpgsign
    # enabled without a working key — every commit would fail.
    if [[ -n "$(git config --global --includes --get user.signingkey 2>/dev/null)" ]]; then
        pass git-signingkey 'user.signingkey set'
    else
        fail git-signingkey 'git config --global user.signingkey'
    fi
    if [[ "$(git config --global --includes --get commit.gpgsign 2>/dev/null)" != 'true' ]]; then
        pass git-commit-signing 'signing off until a working key is configured'
    elif echo test |
        gpg --batch --yes --clearsign -u "$(git config --global --includes --get user.signingkey)" >/dev/null 2>&1; then
        pass git-commit-signing 'commit.gpgsign true (signing key works)'
    else
        fail git-commit-signing 'commit.gpgsign true but the signing key cannot sign'
    fi
    # The gh CLI per-URL override must be gone: the libsecret helper serves
    # github.com/gist.github.com, so one keyring credential covers every
    # repo (config/dev/gitconfig.sh).
    if git config --global --includes --get-all credential.https://github.com.helper 2>/dev/null |
        grep -qxF '!/usr/bin/gh auth git-credential'; then
        fail git-gh-helper 'gh auth git-credential override still set for https://github.com'
    else
        pass git-gh-helper 'libsecret serves https://github.com (no gh override)'
    fi
}

validate_config_ufw() {
    if sudo ufw status 2>/dev/null | grep -qi 'Status: active'; then
        pass ufw-active 'ufw enabled'
    else
        fail ufw-active 'ufw status active'
    fi
}

validate_config_system_core() {
    check_path logind-lid /etc/systemd/logind.conf.d/50-lid.conf
    check_path sysctl-keepalive /etc/sysctl.d/99-tcp-keepalive.conf
}

validate_config_system() {
    section 'System'
    validate_config_ufw
    validate_config_system_core
}
