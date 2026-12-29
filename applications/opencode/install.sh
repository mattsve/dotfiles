#!/bin/bash
set -euo pipefail
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# shellcheck source=../lib.sh
source "${SCRIPT_DIR}/../lib.sh"

append_if_missing "${HOME}/.zshenv" 'export OPENCODE_EXPERIMENTAL_PLAN_MODE=1'

# Private profile: a client command and a sandboxed server run by launchd
mkdir -p "${HOME}/.local/bin" "${HOME}/.local/share/opencode-private" "${HOME}/.local/state/opencode-private" "${HOME}/.config/opencode-private-server" "${HOME}/Library/LaunchAgents"
chmod 700 "${HOME}/.local/share/opencode-private" "${HOME}/.local/state/opencode-private"
if [[ ! -e "${HOME}/.local/bin/opencode-private" && ! -L "${HOME}/.local/bin/opencode-private" ]]; then
    ln -s "${SCRIPT_DIR}/opencode-private" "${HOME}/.local/bin/opencode-private"
fi

password_file="${HOME}/.config/opencode-private-server/password"
if [[ ! -s "$password_file" ]]; then
    (umask 077; openssl rand -hex 24 > "$password_file")
fi

# The restart job restarts the server when Homebrew upgrades opencode
for label in com.mattsve.opencode-private-server com.mattsve.opencode-private-restart; do
    plist="${HOME}/Library/LaunchAgents/${label}.plist"
    sed "s|__HOME__|${HOME}|g" "${SCRIPT_DIR}/${label}.plist" > "$plist"
    if launchctl print "gui/$(id -u)/${label}" &>/dev/null; then
        launchctl bootout "gui/$(id -u)/${label}"
        while launchctl print "gui/$(id -u)/${label}" &>/dev/null; do sleep 0.5; done
    fi
    launchctl bootstrap "gui/$(id -u)" "$plist"
done
