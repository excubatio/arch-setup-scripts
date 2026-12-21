#!/bin/bash

# ~/.gitconfig is a symlink into the dotfiles clone (config/git/gitconfig via
# the dotfiles manifest), so shared values ship with the clone and this script
# manages only ~/.gitconfig.local — the shared gitconfig ends with
# [include] path = ~/.gitconfig.local and a missing include file is silently
# ignored. Per-machine writes go through `git config -f`; writing with
# `git config --global` would edit through the symlink and dirty the clone.

local_config="$HOME/.gitconfig.local"
touch "$local_config"

# Per-machine credential helper (libsecret on Arch).
credential_helper="/usr/bin/git-credential-libsecret"
if [[ -x "$credential_helper" ]]; then
    git config -f "$local_config" credential.helper "$credential_helper" 2>/dev/null || true
fi

# Shared Git pre-commit hook (copied by config/dotfiles.sh); write only when
# no hooks path is configured yet. Scoped reads do not follow include
# directives by default, so pass --includes to see ~/.gitconfig.local too.
if ! git config --global --includes core.hooksPath >/dev/null 2>&1; then
    git config -f "$local_config" core.hooksPath "$HOME/.config/githooks" 2>/dev/null || true
fi

# Placeholder signing key: a fresh GPG key is created per machine, so the
# real key ID must be set here (or via `git config -f ~/.gitconfig.local
# user.signingkey`) after provisioning. commit.gpgsign is only enabled when a
# matching key exists, otherwise signed commits would fail until the key is
# configured. The placeholder is written only when no key is configured, so
# config re-runs never clobber a per-machine key that already signs
# (validation also expects a non-empty user.signingkey).
if [[ -z "$(git config -f "$local_config" --get user.signingkey 2>/dev/null)" ]]; then
    git config -f "$local_config" user.signingkey PLACEHOLDER_SIGNING_KEY
fi
if echo test | gpg --batch --yes --clearsign -u "$(git config -f "$local_config" --get user.signingkey)" >/dev/null 2>&1; then
    git config -f "$local_config" commit.gpgsign true 2>/dev/null || true
else
    git config -f "$local_config" --unset-all commit.gpgsign 2>/dev/null || true
fi

# GitHub credentials: the libsecret helper configured above also serves
# github.com and gist.github.com, so one keyring credential covers every
# repo. Remove any legacy gh CLI override (gh's `auth login` writes a helper
# reset + useHttpPath that would bypass libsecret and leave machines
# prompting for a password once gh logs out); guarded --unset-all so a config
# without these keys is not fatal.
git config -f "$local_config" --unset-all credential.https://github.com.helper 2>/dev/null || true
git config -f "$local_config" --unset-all credential.https://github.com.useHttpPath 2>/dev/null || true
git config -f "$local_config" --unset-all credential.https://gist.github.com.helper 2>/dev/null || true
git config -f "$local_config" --unset-all credential.https://gist.github.com.useHttpPath 2>/dev/null || true
