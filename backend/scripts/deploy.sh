#!/usr/bin/env bash
# Production deploy: pull the latest code from GitHub, build, migrate and
# restart. Run on the server:  bash /var/www/hesperis/app/backend/scripts/deploy.sh
# Nothing is restarted if a step fails; the running version keeps serving.
set -euo pipefail

BRANCH="${BRANCH:-master}"
APP="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="/opt/node-24/bin:$PATH"

cd "$APP"
echo "==> Pulling $BRANCH"
git fetch --quiet origin "$BRANCH"
git merge --ff-only "origin/$BRANCH"
echo "    now at $(git log -1 --format='%h %s')"

echo "==> Installing dependencies"
npm ci --no-audit --no-fund --loglevel=error

echo "==> Building"
npm run build --silent

echo "==> Applying migrations"
npx prisma migrate deploy

echo "==> Restarting"
if pm2 describe hesperis-api >/dev/null 2>&1; then
  pm2 restart hesperis-api --update-env >/dev/null
else
  pm2 start ecosystem.config.cjs >/dev/null
fi
pm2 save >/dev/null

PORT="$(grep -E '^PORT=' .env | cut -d= -f2)"
for _ in $(seq 1 20); do
  if curl -fsS "http://127.0.0.1:${PORT:-3100}/api/v1/health" >/dev/null 2>&1; then
    echo "==> Healthy: $(git log -1 --format='%h %s')"
    exit 0
  fi
  sleep 1
done
echo "!! Health check failed. Logs: pm2 logs hesperis-api" >&2
exit 1
