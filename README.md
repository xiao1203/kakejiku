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

### 手持ちの ttf / otf を使う

1. フォントファイルを `my_fonts/` に置く
2. `fonts.json` に `url` の代わりに `file` で1行足す

   ```json
   {"name": "手持ちのフォント", "file": "my_fonts/MyBrush.ttf"}
   ```

3. `docker compose up -d --build`

- `my_fonts/` の中身は `.gitignore` で git に入れない（再配布できないフォントが多いため）。clone しただけの環境では、`file` のフォントは一覧に出ないだけでエラーにはならない
- 日本語のファイル名でもよい
- 収録している字が少ないフォントでは、入っていない字を入力するとエラーで知らせる
- `make check` で `fonts.json` の書き間違い（`file` を `url` と書いた、ファイルが無い など）を確かめられる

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
