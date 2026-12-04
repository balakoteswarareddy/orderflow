"""OrderFlow: deployment practice application."""
import json
import os
import sqlite3
from pathlib import Path
from wsgiref.simple_server import make_server

ROOT = Path(__file__).resolve().parent
DB = os.getenv("DB_PATH", str(ROOT / "data" / "orders.db"))
PRODUCTS = {"Keyboard": 1499, "Mouse": 699, "Headset": 1999}


def connect():
    Path(DB).parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(DB, timeout=5)
    db.row_factory = sqlite3.Row
    db.execute("CREATE TABLE IF NOT EXISTS orders (id INTEGER PRIMARY KEY, product TEXT NOT NULL, quantity INTEGER NOT NULL, total INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'Received')")
    return db


def application(env, start_response):
    path, method = env["PATH_INFO"], env["REQUEST_METHOD"]
    status, content_type = "200 OK", "application/json"
    try:
        if method == "GET" and path == "/":
            content_type = "text/html; charset=utf-8"
            body = (ROOT / "index.html").read_bytes()
        elif method == "GET" and path == "/health":
            body = b'{"status":"ok"}'
        elif method == "GET" and path == "/ready":
            with connect() as db:
                db.execute("SELECT 1")
            body = b'{"status":"ready"}'
        elif method == "GET" and path == "/api/products":
            body = json.dumps(PRODUCTS).encode()
        elif path == "/api/orders" and method == "GET":
            with connect() as db:
                rows = db.execute("SELECT * FROM orders ORDER BY id DESC").fetchall()
            body = json.dumps([dict(row) for row in rows]).encode()
        elif path == "/api/orders" and method == "POST":
            try:
                length = int(env.get("CONTENT_LENGTH") or 0)
                if not 0 < length <= 4096:
                    raise ValueError()
                data = json.loads(env["wsgi.input"].read(length))
                product, qty = data["product"], data["quantity"]
                if not isinstance(product, str) or product not in PRODUCTS or type(qty) is not int or not 1 <= qty <= 100:
                    raise ValueError()
            except (ValueError, KeyError, TypeError):
                status, body = "400 Bad Request", b'{"error":"Select a product and quantity from 1 to 100"}'
            else:
                with connect() as db:
                    cur = db.execute("INSERT INTO orders(product,quantity,total) VALUES(?,?,?)", (product, qty, PRODUCTS[product]*qty))
                    order_id = cur.lastrowid
                status, body = "201 Created", json.dumps({"id": order_id, "status": "Received"}).encode()
        else:
            status, body = "404 Not Found", b'{"error":"Not found"}'
    except (OSError, sqlite3.Error):
        status, body = "503 Service Unavailable", b'{"error":"Service temporarily unavailable"}'
    start_response(status, [("Content-Type", content_type), ("Content-Length", str(len(body))), ("Cache-Control","no-store")])
    return [body]


if __name__ == "__main__":
    with make_server(os.getenv("HOST", "127.0.0.1"), int(os.getenv("PORT", "8000")), application) as server:
        print("OrderFlow is listening", flush=True)
        server.serve_forever()
