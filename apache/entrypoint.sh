#!/bin/bash
set -e

if [[ $# -eq 0 || $1 == serve ]]; then
    . /etc/apache2/envvars
    exec /usr/sbin/apache2 -D FOREGROUND
fi

# Keep custom commands running as the web user with Apache available.
/etc/init.d/apache2 start
exec runuser -u www-data -- "$@"
