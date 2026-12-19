FROM python:3.12-slim

WORKDIR /app

COPY services/order-service/requirements.txt ./

RUN pip install --no-cache-dir -r requirements.txt

COPY proto/inventory.proto ./proto/

RUN python -m grpc_tools.protoc \
    -I./proto \
    --python_out=. \
    --pyi_out=. \
    --grpc_python_out=. \
    ./proto/inventory.proto

COPY services/order-service/main.py \
    services/order-service/database.py \
    services/order-service/inventory_client.py \
    services/order-service/message_publisher.py ./
    
RUN useradd -m orderuser

USER orderuser

EXPOSE 8002

CMD [ "uvicorn", "main:app", "--host=0.0.0.0", "--port=8002" ]