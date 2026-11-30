#!/bin/sh
set -e

# The nginx image renders templates in /docker-entrypoint.d before starting.
# Resolve the app name at request time so a recreated PHP-FPM container is
# picked up without restarting nginx. Pick the DNS server the runtime uses.
DNS="$(awk '$1 == "nameserver" { print $2; exit }' /etc/resolv.conf)"
if [ -z "$DNS" ]; then
  DNS=127.0.0.11
fi

sed "s/__DNS__/${DNS}/g" \
  /etc/nginx/templates/default.conf.template \
  > /etc/nginx/conf.d/default.conf
