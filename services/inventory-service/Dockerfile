FROM python:3.12-slim

WORKDIR /app

COPY services/inventory-service/requirements.txt ./

RUN pip install --no-cache-dir -r requirements.txt

COPY ./proto/inventory.proto ./proto/

RUN python -m grpc_tools.protoc \
    -I./proto \
    --python_out=. \
    --pyi_out=. \
    --grpc_python_out=. \
    ./proto/inventory.proto
    
COPY services/inventory-service/main.py  services/inventory-service/database.py ./

RUN useradd -m inventoryuser

USER inventoryuser

EXPOSE 50051

CMD [ "python", "main.py" ]