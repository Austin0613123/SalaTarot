FROM python:3.12-slim

WORKDIR /app

# 複製 SalaBackend 所有檔案（純 Python 標準庫，無需額外 pip 套件）
COPY . /app

ENV HOST=0.0.0.0
ENV PORT=8787
ENV SALA_DATA_DIR=/data

VOLUME ["/data"]
EXPOSE 8787

CMD ["python3", "-u", "server.py"]
