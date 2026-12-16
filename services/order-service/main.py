import os
import httpx
import logging
import grpc
from inventory_client import reserve_stock
from urllib.parse import quote
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from database import connect
from message_publisher import publish_order_created

app = FastAPI(title="OrderFlow Order Service")

logger = logging.getLogger("uvicorn.error")

PRODUCT_SERVICE_URL = os.getenv(
    "PRODUCT_SERVICE_URL",
    "http://product-service:8001"
).rstrip("/")


class OrderRequest(BaseModel):
    product: str
    quantity: int = Field(ge=1, le=100, strict=True)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/ready")
def ready():
    try:
        with connect() as db:
            db.execute("SELECT 1 FROM orders LIMIT 1")
        return {"status": "ready"}
    except Exception:
        raise HTTPException(503, "Database unavailable")


@app.get("/api/orders")
def get_orders():
    with connect() as db:
        return db.execute(
            "SELECT * FROM orders ORDER BY id DESC"
        ).fetchall()


@app.post("/api/orders", status_code=201)
def create_order(order: OrderRequest):

    try:
        response = httpx.get(
            f"{PRODUCT_SERVICE_URL}/api/products/"
            f"{quote(order.product, safe='')}",
            timeout=5.0
        )

        if response.status_code == 404:
            raise HTTPException(400, "Product not found")

        response.raise_for_status()
        product = response.json()

    except httpx.TimeoutException as exc:
        logger.error(
        "Product service request timed out: %s",
        type(exc).__name__
        )
        raise HTTPException(
        503, "Product service request timed out"
        ) from exc

    except httpx.HTTPError as exc:
        logger.error(
            "Product service communication failed: %s",
            type(exc).__name__
        )
        raise HTTPException(
            503, "Product service unavailable"
        ) from exc

    total = product["price"] * order.quantity

    try:
        reservation = reserve_stock(
            order.product,
            order.quantity
        )

    except grpc.RpcError as exc:
        logger.error("Inventory RPC failed: %s", exc.code())

        if exc.code() == grpc.StatusCode.DEADLINE_EXCEEDED:
            raise HTTPException(
                504, "Inventory service timed out"
            ) from exc

        if exc.code() == grpc.StatusCode.NOT_FOUND:
            raise HTTPException(
                409, "Product unavailable in inventory"
            ) from exc

        raise HTTPException(
            503, "Inventory service unavailable"
        ) from exc

    if not reservation.success:
        raise HTTPException(409, reservation.message)
    with connect() as db:
        result = db.execute("""
            INSERT INTO orders
                (product, quantity, total)
            VALUES (%s, %s, %s)
            RETURNING id
        """, (
            order.product,
            order.quantity,
            total
        )).fetchone()

        if result is None:
            logger.error("Order insertion returned no ID")
            raise HTTPException(
                500, "Order creation failed"
            )
            
    try:
        publish_order_created(
            order_id=result["id"],
            product=order.product,
            quantity=order.quantity,
            total=total
        )

    except Exception as exc:
        logger.error(
            "Order saved but notification publishing failed: "
            "order_id=%s error=%s",
            result["id"],
            type(exc).__name__
        )
    return {
        "id": result["id"],
        "status": "Received"
    }
