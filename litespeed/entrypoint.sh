#!/bin/bash
set -e

if [[ $# -eq 0 || $1 == serve ]]; then
    # Keep the package's regular log files visible in container logs.
    tail -F /usr/local/lsws/logs/stderr.log /usr/local/lsws/logs/error.log &
    exec /usr/local/lsws/bin/openlitespeed -n
fi

# Keep custom commands running as the web user with OpenLiteSpeed available.
/usr/local/lsws/bin/lswsctrl start
exec runuser -u www-data -- "$@"
