from fastapi import FastAPI, HTTPException
from database import connect

app = FastAPI(title="OrderFlow Product Service")


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/ready")
def ready():
    try:
        with connect() as db:
            db.execute("SELECT 1 FROM products LIMIT 1")
        return {"status": "ready"}
    except Exception:
        raise HTTPException(503, "Database unavailable")


@app.get("/api/products")
def get_products():
    with connect() as db:
        rows = db.execute(
            "SELECT name, price FROM products ORDER BY name"
        ).fetchall()

    return {row["name"]: row["price"] for row in rows}


@app.get("/api/products/{product_name}")
def get_product(product_name: str):
    with connect() as db:
        product = db.execute(
            "SELECT name, price FROM products WHERE name = %s",
            (product_name,)
        ).fetchone()

    if not product:
        raise HTTPException(404, "Product not found")

    return product
