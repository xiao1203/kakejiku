FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# fonts.json の url のフォントをダウンロードし、イメージに入れる（実行時はネットに出ない）
COPY fonts.json .
RUN python -c "\
import json, os, urllib.request; \
os.makedirs('fonts', exist_ok=True); \
[urllib.request.urlretrieve(f['url'], os.path.join('fonts', os.path.basename(f['url']))) or print('downloaded', f['name']) \
 for f in json.load(open('fonts.json', encoding='utf-8')) if 'url' in f]"

# fonts.json の file のフォント（my_fonts/ に置いたもの）をコピーする。無いものは警告だけ出し、一覧に出さない
# （my_fonts/ は git に入れないので、clone しただけの環境では無いのが普通）
# （Mac の日本語ファイル名は濁点が分かれた形 NFD なので、fonts.json と合うよう NFC に直す）
COPY my_fonts/ my_fonts/
RUN python -c "\
import json, os, unicodedata as u; \
[os.rename(os.path.join('my_fonts', n), os.path.join('my_fonts', u.normalize('NFC', n))) for n in os.listdir('my_fonts')]; \
missing = [f['file'] for f in json.load(open('fonts.json', encoding='utf-8')) if 'file' in f and not os.path.isfile(u.normalize('NFC', f['file']))]; \
print('[注意] fonts.json の file が見つからないので一覧に出しません: ' + ', '.join(missing)) if missing else None"

COPY app.py .

EXPOSE 8090
CMD ["streamlit", "run", "app.py", \
     "--server.port=8090", "--server.address=0.0.0.0", \
     "--server.headless=true", "--browser.gatherUsageStats=false"]
