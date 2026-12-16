#!/bin/bash
set -e

if [[ $# -eq 0 || $1 == serve ]]; then
    log_dir=/usr/local/lsws/logs
    touch "$log_dir/access.log" "$log_dir/error.log" "$log_dir/stderr.log"
    tail -q -F "$log_dir/access.log" &
    tail -q -F "$log_dir/error.log" "$log_dir/stderr.log" >&2 &
    exec /usr/local/lsws/bin/openlitespeed -n
fi

# Keep custom commands running as the web user with OpenLiteSpeed available.
/usr/local/lsws/bin/lswsctrl start
exec runuser -u www-data -- "$@"
