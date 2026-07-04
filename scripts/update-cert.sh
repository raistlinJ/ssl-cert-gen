#!/bin/sh
set -eu

CERT_DIR="${CERT_DIR:-/certs}"
CRT_PATH="$CERT_DIR/server.crt"
KEY_PATH="$CERT_DIR/server.key"
LETSENCRYPT_DOMAIN="${LETSENCRYPT_DOMAIN:-}"
LETSENCRYPT_EMAIL="${LETSENCRYPT_EMAIL:-}"
LETSENCRYPT_ADDITIONAL_DOMAINS="${LETSENCRYPT_ADDITIONAL_DOMAINS:-}"
LETSENCRYPT_STAGING="${LETSENCRYPT_STAGING:-false}"

mkdir -p "$CERT_DIR"

if [ -z "$LETSENCRYPT_DOMAIN" ]; then
  echo "LETSENCRYPT_DOMAIN is required."
  exit 1
fi

if [ -z "$LETSENCRYPT_EMAIL" ]; then
  echo "LETSENCRYPT_EMAIL is required."
  exit 1
fi

issue_or_renew_cert() {
  set --
  set -- "$@" certbot certonly --webroot -w /var/www/certbot --non-interactive --agree-tos --keep-until-expiring
  set -- "$@" --preferred-challenges http --email "$LETSENCRYPT_EMAIL" --cert-name "$LETSENCRYPT_DOMAIN"
  set -- "$@" -d "$LETSENCRYPT_DOMAIN"

  if [ -n "$LETSENCRYPT_ADDITIONAL_DOMAINS" ]; then
    old_ifs="$IFS"
    IFS=','
    for domain in $LETSENCRYPT_ADDITIONAL_DOMAINS; do
      IFS="$old_ifs"
      trimmed="$(echo "$domain" | tr -d '[:space:]')"
      if [ -n "$trimmed" ]; then
        set -- "$@" -d "$trimmed"
      fi
      IFS=','
    done
    IFS="$old_ifs"
  fi

  case "$LETSENCRYPT_STAGING" in
    true|TRUE|1|yes|YES|on|ON)
      set -- "$@" --staging
      ;;
  esac

  "$@"
}

sync_cert_files() {
  live_dir="/etc/letsencrypt/live/$LETSENCRYPT_DOMAIN"

  if [ ! -f "$live_dir/fullchain.pem" ] || [ ! -f "$live_dir/privkey.pem" ]; then
    echo "Issued certificate files were not found in $live_dir"
    exit 1
  fi

  tmp_crt="$(mktemp)"
  tmp_key="$(mktemp)"

  cp "$live_dir/fullchain.pem" "$tmp_crt"
  cp "$live_dir/privkey.pem" "$tmp_key"

  chmod 644 "$tmp_crt"
  chmod 600 "$tmp_key"

  mv "$tmp_crt" "$CRT_PATH"
  mv "$tmp_key" "$KEY_PATH"

  echo "Certificate synced: $CRT_PATH"
  certbot certificates --cert-name "$LETSENCRYPT_DOMAIN"
}

echo "Requesting/renewing Let's Encrypt certificate for $LETSENCRYPT_DOMAIN"
issue_or_renew_cert
sync_cert_files
