#!/bin/bash
set -euo pipefail
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# shellcheck source=../lib.sh
source "${SCRIPT_DIR}/../lib.sh"

# gh wrapper that runs through the 1Password shell plugin, found before
# Homebrew's gh because ~/.local/bin is first in PATH (see applications/zsh).
mkdir -p "${HOME}/.local/bin"
if [[ ! -e "${HOME}/.local/bin/gh" && ! -L "${HOME}/.local/bin/gh" ]]; then
    ln -s "${SCRIPT_DIR}/gh" "${HOME}/.local/bin/gh"
fi

if [[ ! -f "${HOME}/.config/op/plugins/gh.json" ]]; then
    echo "  Run 'op plugin init gh' to choose which 1Password item gh should use"
fi

