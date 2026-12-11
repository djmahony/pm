#!/usr/bin/env bash
set -e
# Stop Git Bash on Windows rewriting the container path in -v
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")/.."

docker build -t pm-app .
docker rm -f pm-app >/dev/null 2>&1 || true
docker run -d --name pm-app -p 8000:8000 --env-file .env -v pm-data:/app/data pm-app
echo "Running at http://localhost:8000"
