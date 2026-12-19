import os
import grpc
import inventory_pb2
import inventory_pb2_grpc

INVENTORY_SERVICE_ADDRESS = os.getenv(
    "INVENTORY_SERVICE_ADDRESS",
    "inventory-service:50051"
)

channel = grpc.insecure_channel(
    INVENTORY_SERVICE_ADDRESS
)

stub = inventory_pb2_grpc.InventoryServiceStub(channel)


def reserve_stock(product: str, quantity: int):
    request = inventory_pb2.ReserveRequest(
        product=product,
        quantity=quantity
    )

    return stub.ReserveStock(request, timeout=5.0)


def check_stock(product: str):
    request = inventory_pb2.StockRequest(
        product=product
    )

    return stub.CheckStock(request, timeout=5.0)