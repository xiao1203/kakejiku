# 毛筆 縦書き PNG

入力した1〜5文字を毛筆フォントで縦書きにし、背景透過のPNGで保存するアプリ（Streamlit）。

## 起動（Mac）

```sh
docker compose up -d --build   # または make up
```

ブラウザで http://localhost:8090 を開く。

止めるとき：`docker compose down`（または `make down`）

## 使い方

1. 文字を入れる（1〜5文字。漢字・ひらがな・カタカナと「ー」「〜」「々」）
2. フォントと文字色（黒（墨）／朱）を選ぶ
3. プレビューを確認して「PNGをダウンロード」

- プレビューの市松模様は透過部分を示すだけで、PNGには入らない
- 「ー」「〜」は縦向きに回し、小さい「ゃ」「っ」などは右上に寄せる
- 選んだフォントに無い字があるとエラーになる

## フォントの追加

`fonts.json` に1行足して、作り直すだけ。

```json
[
  {"name": "Yuji Syuku", "url": "https://raw.githubusercontent.com/google/fonts/main/ofl/yujisyuku/YujiSyuku-Regular.ttf"},
  {"name": "Yuji Boku",  "url": "https://raw.githubusercontent.com/google/fonts/main/ofl/yujiboku/YujiBoku-Regular.ttf"},
  {"name": "Yuji Mai",   "url": "https://raw.githubusercontent.com/google/fonts/main/ofl/yujimai/YujiMai-Regular.ttf"},
  {"name": "新しいフォント", "url": "https://raw.githubusercontent.com/google/fonts/main/ofl/xxxx/Xxxx-Regular.ttf"}
]
```

```sh
docker compose up -d --build
```

- `name` はプルダウンに出る名前、`url` はフォントファイル（.ttf / .otf）の直リンク
- Google Fonts なら https://github.com/google/fonts の `ofl/<フォント名>/` にあるファイルを開き、
  `https://raw.githubusercontent.com/google/fonts/main/ofl/...` の形で書く
- 最後の行以外は行末に `,` が要る（JSONの決まり）
- フォントは `docker build` のときにダウンロードしてイメージに入れる。動いている間はネットに出ない

## 設定の変更

文字色・文字サイズ（1文字約400px）・字の間隔・余白は `app.py` の先頭にある定数で変えられる。
変えたら `docker compose up -d --build`。

## ファイル

| ファイル | 中身 |
|---|---|
| `app.py` | アプリ本体 |
| `fonts.json` | フォントの名前とダウンロード先 |
| `requirements.txt` | Pythonのライブラリ |
| `Dockerfile` | イメージの作り方（ここで fonts.json のフォントを取ってくる） |
| `docker-compose.yml` | ポート（既定 8090、`.env` で変更）、ヘルスチェック、`restart: unless-stopped` |
| `.env.example` | `.env` の見本（公開するアドレスとポート。無ければ 0.0.0.0:8090） |
| `Makefile` | `make up` / `make down` / `make logs` / `make check` |
