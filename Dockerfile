FROM python:3.10-slim

WORKDIR /app

RUN pip install --no-cache-dir tzdata

COPY loja/ ./loja/
COPY dados/ ./dados/

CMD ["python", "-m", "loja"]
