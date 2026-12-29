#!/bin/bash
set -euo pipefail
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# shellcheck source=../lib.sh
source "${SCRIPT_DIR}/../lib.sh"

append_if_missing "${HOME}/.zshenv" 'export OPENCODE_EXPERIMENTAL_PLAN_MODE=1'

# Profile chooser, and the private profile: a client command and a sandboxed server run by launchd
mkdir -p "${HOME}/.local/bin" "${HOME}/.local/share/opencode-private" "${HOME}/.local/state/opencode-private" "${HOME}/.config/opencode-private-server" "${HOME}/Library/LaunchAgents"
chmod 700 "${HOME}/.local/share/opencode-private" "${HOME}/.local/state/opencode-private"
for command in opencode opencode-private; do
    if [[ ! -e "${HOME}/.local/bin/${command}" && ! -L "${HOME}/.local/bin/${command}" ]]; then
        ln -s "${SCRIPT_DIR}/${command}" "${HOME}/.local/bin/${command}"
    fi
done

# Keep the desktop app from starting its own local server, which is not sandboxed
if [[ ! -e "${HOME}/.config/opencode/service.json" ]]; then
    mkdir -p "${HOME}/.config/opencode"
    echo '{ "disabled": true }' > "${HOME}/.config/opencode/service.json"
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

# The server installs its plugins itself, but the client has its own cache and
# skips plugins missing from it. Finds plugins with a pinned version.
{ grep -oE '"[^" ]+@[0-9][^" ]*"' "${SCRIPT_DIR}/../../.config/opencode-private/opencode.jsonc" || true; } | tr -d '"' |
while read -r plugin; do
    "${HOME}/.local/bin/opencode-private" plugin add "$plugin" < /dev/null
done
