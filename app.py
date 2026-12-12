"""OrderFlow v2: PostgreSQL-backed application."""

import json
import os
import logging
from pathlib import Path
from wsgiref.simple_server import make_server

import psycopg
from azure.core.exceptions import AzureError
from database import connect

ROOT = Path(__file__).resolve().parent

PRODUCTS = {
    "Keyboard": 1499,
    "Mouse": 699,
    "Headset": 1999
}

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("orderflow")


def application(env, start_response):

    path = env["PATH_INFO"]
    method = env["REQUEST_METHOD"]

    status = "200 OK"
    content_type = "application/json"

    try:
        if method == "GET" and path == "/":
            content_type = "text/html; charset=utf-8"
            body = (ROOT / "index.html").read_bytes()

        elif method == "GET" and path == "/health":
            body = b'{"status":"ok"}'

        elif method == "GET" and path == "/ready":
            with connect() as db:
                db.execute("SELECT 1 FROM orders LIMIT 1")

            body = b'{"status":"ready"}'

        elif method == "GET" and path == "/api/products":
            body = json.dumps(PRODUCTS).encode()

        elif method == "GET" and path == "/api/orders":

            with connect() as db:
                rows = db.execute("""
                    SELECT *
                    FROM orders
                    ORDER BY id DESC
                """).fetchall()

            body = json.dumps(rows).encode()

        elif method == "POST" and path == "/api/orders":

            try:
                length = int(env.get("CONTENT_LENGTH") or 0)

                if not 0 < length <= 4096:
                    raise ValueError()

                data = json.loads(env["wsgi.input"].read(length))

                product = data["product"]
                qty = data["quantity"]

                if (
                    not isinstance(product, str)
                    or product not in PRODUCTS
                    or type(qty) is not int
                    or not 1 <= qty <= 100
                ):
                    raise ValueError()

            except (ValueError, KeyError, TypeError):
                status = "400 Bad Request"
                body = (
                    b'{"error":"Select a product and '
                    b'quantity from 1 to 100"}'
                )

            else:
                with connect() as db:
                    row = db.execute("""
                        INSERT INTO orders
                        (product, quantity, total)
                        VALUES (%s, %s, %s)
                        RETURNING id
                    """, (
                        product,
                        qty,
                        PRODUCTS[product] * qty
                    )).fetchone()

                status = "201 Created"

                body = json.dumps({
                    "id": row["id"],
                    "status": "Received"
                }).encode()

        else:
            status = "404 Not Found"
            body = b'{"error":"Not found"}'

    except (OSError, psycopg.Error, AzureError,
            KeyError, ValueError) as exc:

        logger.error(
            "Service operation failed: %s",
            type(exc).__name__
        )

        status = "503 Service Unavailable"
        body = b'{"error":"Service temporarily unavailable"}'

    start_response(status, [
        ("Content-Type", content_type),
        ("Content-Length", str(len(body))),
        ("Cache-Control", "no-store")
    ])

    return [body]


if __name__ == "__main__":

    with make_server(
        os.getenv("HOST", "127.0.0.1"),
        int(os.getenv("PORT", "8000")),
        application
    ) as server:

        print("OrderFlow v2 is listening", flush=True)
        server.serve_forever()
