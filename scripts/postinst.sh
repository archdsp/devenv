#!/bin/sh
set -e
if [ "$1" = configure ] && [ -t 1 ] && [ "${DEBIAN_FRONTEND:-}" != noninteractive ]; then
  event=install
  if [ -n "${2:-}" ]; then event=upgrade; fi
  /bin/bash /usr/share/archdsp-devenv/scripts/squirtle.sh "$event" || :
fi
