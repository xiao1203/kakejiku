.PHONY: help check up down logs deploy

help: ## コマンド一覧
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-8s\033[0m %s\n", $$1, $$2}'

check: ## fonts.json の書き方と app.py の文法を確認
	@python3 -m json.tool fonts.json > /dev/null || { echo "fonts.json の書き方が正しくありません（行末の , など）"; exit 1; }
	@python3 -c "import json, os, sys; e = json.load(open('fonts.json', encoding='utf-8')); \
		bad = [f.get('name', '?') for f in e if 'name' not in f or ('url' in f) == ('file' in f)]; \
		local = [f['name'] for f in e if not f.get('url', 'http').startswith('http')]; \
		local and sys.exit('手持ちのフォントは url ではなく file に書いてください: ' + ', '.join(local)); \
		missing = [f['file'] for f in e if 'file' in f and not os.path.isfile(f['file'])]; \
		bad and sys.exit('name と、url か file のどちらか一方が要ります: ' + ', '.join(bad)); \
		missing and print('[注意] file が見つからないので一覧に出ません: ' + ', '.join(missing)); \
		print('fonts.json OK')"
	@python3 -m py_compile app.py && echo "app.py OK"

up: ## Mac で起動（docker compose up -d --build）
	docker compose up -d --build

down: ## 停止
	docker compose down

logs: ## ログを表示
	docker compose logs -f

deploy: check ## サーバーへデプロイ（設定は deploy.env。手順は local_server_readme.md）
	./scripts/deploy.sh
