#!/bin/bash
set -e
uid="$(id -u)"
if ! getent passwd "$uid" >/dev/null 2>&1; then
  export NSS_WRAPPER_PASSWD="$(mktemp)"
  export NSS_WRAPPER_GROUP="$(mktemp)"
  cp /etc/passwd "$NSS_WRAPPER_PASSWD"
  cp /etc/group "$NSS_WRAPPER_GROUP"
  echo "dataos:x:${uid}:$(id -g):DataOS:/var/lib/postgresql:/bin/bash" >> "$NSS_WRAPPER_PASSWD"
  export LD_PRELOAD="$(find /usr/lib -name libnss_wrapper.so | head -1)"
fi
exec /usr/local/bin/docker-entrypoint.sh "$@"
