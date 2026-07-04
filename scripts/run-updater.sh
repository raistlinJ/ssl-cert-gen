#!/bin/sh
set -eu

if ! /bin/sh /usr/local/bin/update-cert.sh --once; then
  echo "Initial certificate update failed; will retry on next interval."
fi

while true; do
  sleep "${CHECK_INTERVAL_SECONDS:-43200}"
  if ! /bin/sh /usr/local/bin/update-cert.sh --once; then
    echo "Certificate update attempt failed; keeping container running for retries."
  fi
done
