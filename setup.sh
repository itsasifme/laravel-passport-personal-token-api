#!/usr/bin/env bash
# Sets up laravel-passport-personal-token-api on your machine. Safe to run again.
# Usage: ./setup.sh
set -euo pipefail
cd "$(dirname "$0")"

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing $1. Install it, then run this again."; exit 1; }
}
step() { printf '\n==> %s\n' "$1"; }

need docker
DC="docker compose -f docker-compose.local.yml"

step "Starting the containers"
$DC up -d --build

step "Waiting for the app container to install packages"
for _ in $(seq 60); do
  $DC exec -T app test -f vendor/autoload.php && break
  sleep 5
done

step "Waiting for the database"
for _ in $(seq 60); do
  $DC exec -T app php artisan db:show >/dev/null 2>&1 && break
  sleep 5
done

step "Waiting for the migrations"
# The app container runs the migrations itself when it starts.
for _ in $(seq 60); do
  $DC exec -T app php artisan migrate:status >/dev/null 2>&1 && break
  sleep 5
done

step "Setting up Passport"
if ! $DC exec -T app test -f storage/oauth-private.key; then
  $DC exec -T app php artisan passport:keys --no-interaction
  $DC exec -T app php artisan passport:client --personal --no-interaction
  echo "Save the client ID and secret above. You need them to log in."
fi

echo
echo "All set. The API runs on http://localhost:8000."
