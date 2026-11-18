#!/usr/bin/env bash

PATTERN="(qs|quickshell).*shell\.qml"
OWN_PGID=$(ps -o pgid= -p $$ | tr -d ' ')

# Envoie un signal à chaque instance de quickshell ET à tout son groupe de processus.
# Les widgets lancent des Process{} (bash, pactl, inotifywait...) qui sont dans le groupe
# de qs : si on ne tue que qs, ces enfants deviennent orphelins et tournent indéfiniment.
kill_shell() {
    local sig=$1 pid pgid
    for pid in $(pgrep -f "$PATTERN"); do
        pgid=$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')
        # On ne tue le groupe que si qs en est le chef et que ce n'est pas le nôtre.
        if [ -n "$pgid" ] && [ "$pgid" = "$pid" ] && [ "$pgid" != "$OWN_PGID" ]; then
            kill "-$sig" -- "-$pgid" 2>/dev/null
        else
            kill "-$sig" "$pid" 2>/dev/null
        fi
    done
}

# Kill any existing quickshell instances (and their children)
kill_shell TERM
for _ in {1..20}; do
    pgrep -f "$PATTERN" >/dev/null || break
    sleep 0.05
done

if pgrep -f "$PATTERN" >/dev/null; then
    kill_shell KILL
fi

# If -q is passed, we just quit here
if [[ "$1" == "-q" ]]; then
    exit 0
fi

# Prevent Qt 25-second blocking DBus timeout on xdg-desktop-portal
export QT_NO_XDG_DESKTOP_PORTAL=1

# Launch the unified ShellArie process as a detached daemon
qs -d -p "$(dirname "$(readlink -f "$0")")/shell.qml"
