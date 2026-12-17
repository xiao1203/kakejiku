.PHONY: help check up down logs deploy

help: ## コマンド一覧
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-8s\033[0m %s\n", $$1, $$2}'

check: ## fonts.json の書き方と app.py の文法を確認
	@python3 -m json.tool fonts.json > /dev/null && echo "fonts.json OK" || { echo "fonts.json の書き方が正しくありません（行末の , など）"; exit 1; }
	@python3 -m py_compile app.py && echo "app.py OK"

up: ## Mac で起動（docker compose up -d --build）
	docker compose up -d --build

down: ## 停止
	docker compose down

logs: ## ログを表示
	docker compose logs -f

deploy: check ## サーバーへデプロイ（設定は deploy.env。手順は local_server_readme.md）
	./scripts/deploy.sh
