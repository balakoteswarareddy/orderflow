import os
import logging
from concurrent import futures

import grpc
from grpc_health.v1 import health, health_pb2, health_pb2_grpc

import inventory_pb2
import inventory_pb2_grpc

from database import connect

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("inventory-service")


class InventoryService(
    inventory_pb2_grpc.InventoryServiceServicer
):

    def CheckStock(self, request, context):

        if not request.product.strip():
            context.abort(
                grpc.StatusCode.INVALID_ARGUMENT,
                "Product is required"
            )

        try:
            with connect() as db:
                row = db.execute("""
                    SELECT available_quantity
                    FROM inventory
                    WHERE product = %s
                """, (request.product,)).fetchone()

        except Exception as exc:
            logger.error(
                "Database operation failed: %s",
                type(exc).__name__
            )
            context.abort(
                grpc.StatusCode.UNAVAILABLE,
                "Inventory database unavailable"
            )

        if row is None:
            context.abort(
                grpc.StatusCode.NOT_FOUND,
                "Product not found"
            )

        return inventory_pb2.StockResponse(
            product=request.product,
            available_quantity=row["available_quantity"]
        )

    def ReserveStock(self, request, context):

        if not request.product.strip() or not (
            1 <= request.quantity <= 100
        ):
            context.abort(
                grpc.StatusCode.INVALID_ARGUMENT,
                "Invalid product or quantity"
            )

        try:
            with connect() as db:
                row = db.execute("""
                    UPDATE inventory
                    SET available_quantity =
                        available_quantity - %s
                    WHERE product = %s
                    AND available_quantity >= %s
                    RETURNING available_quantity
                """, (
                    request.quantity,
                    request.product,
                    request.quantity
                )).fetchone()

                if row is None:
                    current = db.execute("""
                        SELECT available_quantity
                        FROM inventory
                        WHERE product = %s
                    """, (
                        request.product,
                    )).fetchone()

        except Exception as exc:
            logger.error(
                "Stock reservation failed: %s",
                type(exc).__name__
            )
            context.abort(
                grpc.StatusCode.UNAVAILABLE,
                "Inventory database unavailable"
            )

        if row is None:
            if current is None:
                context.abort(
                    grpc.StatusCode.NOT_FOUND,
                    "Product not found"
                )

            return inventory_pb2.ReserveResponse(
                success=False,
                remaining_quantity=current[
                    "available_quantity"
                ],
                message="Insufficient stock"
            )

        logger.info(
            "Reserved %s units of %s",
            request.quantity,
            request.product
        )

        return inventory_pb2.ReserveResponse(
            success=True,
            remaining_quantity=row["available_quantity"],
            message="Stock reserved"
        )


def serve():
    port = os.getenv("GRPC_PORT", "50051")

    server = grpc.server(
        futures.ThreadPoolExecutor(max_workers=10)
    )

    inventory_pb2_grpc.add_InventoryServiceServicer_to_server(
        InventoryService(),
        server
    )

    health_service = health.HealthServicer()

    health_pb2_grpc.add_HealthServicer_to_server(
        health_service,
        server
    )

    health_service.set(
        "",
        health_pb2.HealthCheckResponse.SERVING
    )

    health_service.set(
        "orderflow.inventory.InventoryService",
        health_pb2.HealthCheckResponse.SERVING
    )

    if server.add_insecure_port(f"[::]:{port}") == 0:
        raise RuntimeError("Failed to bind gRPC port")

    server.start()

    logger.info(
        "Inventory gRPC server listening on port %s",
        port
    )

    server.wait_for_termination()


if __name__ == "__main__":
    serve()
