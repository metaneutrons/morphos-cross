#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Audits, installs and tests a formula from a throwaway tap, with the URLs it names, and removes it again.
# The commands are the ones the public tap runs before it merges.
#
#   homebrew.sh FORMULA
set -euo pipefail

formula=${1:?usage: homebrew.sh FORMULA}
[[ -f $formula ]] || { printf 'ERROR: %s does not exist\n' "$formula" >&2; exit 1; }
name=$(basename "$formula" .rb)
tap=morphos-cross/qualification
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1

# The cleanup uninstalls the formula, which must never hit an installation somebody uses.
if brew list --formula "$name" >/dev/null 2>&1; then
    printf 'ERROR: %s is already installed here\n' "$name" >&2
    exit 1
fi

cleanup() {
    brew uninstall "$tap/$name" >/dev/null 2>&1 || true
    brew untap --force "$tap" >/dev/null 2>&1 || true
}
trap cleanup EXIT

brew tap-new --no-git "$tap"
brew trust --tap "$tap"
install -m 0644 "$formula" "$(brew --repository "$tap")/Formula/$name.rb"
brew audit --strict "$tap/$name"
brew install "$tap/$name"
brew test "$tap/$name"
printf 'ok: %s was audited, installed and tested\n' "$name"
