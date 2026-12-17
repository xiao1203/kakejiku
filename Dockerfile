FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# fonts.json を読んでフォントをダウンロードし、イメージに入れる（実行時はネットに出ない）
COPY fonts.json .
RUN python -c "\
import json, os, urllib.request; \
os.makedirs('fonts', exist_ok=True); \
[urllib.request.urlretrieve(f['url'], os.path.join('fonts', os.path.basename(f['url']))) or print('downloaded', f['name']) \
 for f in json.load(open('fonts.json', encoding='utf-8'))]"

COPY app.py .

EXPOSE 8090
CMD ["streamlit", "run", "app.py", \
     "--server.port=8090", "--server.address=0.0.0.0", \
     "--server.headless=true", "--browser.gatherUsageStats=false"]
