FROM python:3.12-slim

WORKDIR /app

RUN pip install --no-cache-dir gunicorn

COPY app.py index.html ./

RUN useradd -m appuser && \
    mkdir -p /app/data && \
    chown -R appuser:appuser /app 

USER appuser

EXPOSE 8000

CMD ["gunicorn", "--workers=2", "--bind=0.0.0.0:8000", "--access-logfile=-", "app:application"]


