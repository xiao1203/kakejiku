#!/usr/bin/env bash
# サーバーへのデプロイ: rsync でコードを送り、サーバーで docker compose up -d --build を実行する。
# 使い方: make deploy
set -euo pipefail

cd "$(dirname "$0")/.."

# 接続先と配置先は deploy.env（git には入れない）か環境変数で渡す。環境変数が優先
env_host="${DEPLOY_HOST:-}"
env_dir="${DEPLOY_DIR:-}"
if [[ -f deploy.env ]]; then
    # shellcheck disable=SC1091
    source deploy.env
fi
DEPLOY_HOST="${env_host:-${DEPLOY_HOST:-}}"
DEPLOY_DIR="${env_dir:-${DEPLOY_DIR:-}}"
if [[ -z "$DEPLOY_HOST" || -z "$DEPLOY_DIR" ]]; then
    echo "DEPLOY_HOST と DEPLOY_DIR を deploy.env か環境変数で指定してください。" >&2
    exit 1
fi

echo "==> コードを送ります ($DEPLOY_HOST:$DEPLOY_DIR)"
ssh "$DEPLOY_HOST" "mkdir -p '$DEPLOY_DIR'"
rsync -az --delete \
    --exclude .git --exclude .env --exclude deploy.env --exclude local_server_readme.md \
    --exclude __pycache__ --exclude .DS_Store \
    ./ "$DEPLOY_HOST:$DEPLOY_DIR/"

echo "==> イメージを作り直して起動します"
ssh "$DEPLOY_HOST" "cd '$DEPLOY_DIR' && test -f .env || { echo '.env がありません。local_server_readme.md を見て作成してください。' >&2; exit 1; }"
ssh "$DEPLOY_HOST" "cd '$DEPLOY_DIR' && docker compose up -d --build"

echo "==> 起動を待ちます"
status=""
for _ in $(seq 1 36); do
    status="$(ssh "$DEPLOY_HOST" "cd '$DEPLOY_DIR' && docker compose ps --format '{{.Status}}' app")"
    case "$status" in
        *"(healthy)"*)
            echo "デプロイが完了しました: $status"
            exit 0
            ;;
        *unhealthy* | Exited* | Restarting*)
            echo "起動に失敗しました: $status" >&2
            echo "ログ: ssh $DEPLOY_HOST 'cd $DEPLOY_DIR && docker compose logs --tail 50 app'" >&2
            exit 1
            ;;
    esac
    sleep 5
done
echo "3分待っても healthy になりませんでした: $status" >&2
exit 1
