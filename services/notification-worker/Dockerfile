FROM python:3.12-slim

WORKDIR /app

COPY services/notification-worker/requirements.txt ./

RUN pip install --no-cache-dir -r requirements.txt

COPY services/notification-worker/main.py \
    services/notification-worker/blob_uploader.py ./

RUN useradd -m notificationuser

USER notificationuser

CMD ["python", "main.py"]