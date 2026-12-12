import sqlite3
from database import connect

SOURCE = "file:/migration-source/orders.db?mode=ro"


def migrate():

    source = sqlite3.connect(SOURCE, uri=True)

    try:
        rows = source.execute("""
            SELECT id, product, quantity, total, status
            FROM orders
            ORDER BY id
        """).fetchall()

        print(f"Source orders: {len(rows)}")

        for old_id, product, quantity, total, status in rows:
            if not product or quantity <= 0 or total < 0:
                raise ValueError(f"Invalid order: {old_id}")

        if not rows:
            print("Nothing to migrate")
            return

        with connect() as target:

            before = target.execute(
                "SELECT COUNT(*) AS count FROM public.orders"
            ).fetchone()["count"]

            for old_id, product, quantity, total, status in rows:

                result = target.execute("""
                    INSERT INTO public.orders
                    (product, quantity, total, status)
                    VALUES (%s, %s, %s, %s)
                    RETURNING id
                """, (
                    product, quantity, total, status
                )).fetchone()

                print(
                    f"SQLite ID {old_id} -> "
                    f"PostgreSQL ID {result['id']}"
                )

            after = target.execute(
                "SELECT COUNT(*) AS count FROM public.orders"
            ).fetchone()["count"]

            if after - before != len(rows):
                raise RuntimeError("Record count mismatch")

        print("Migration committed successfully")
        print(f"Previous PostgreSQL orders: {before}")
        print(f"Migrated orders: {len(rows)}")
        print(f"Total PostgreSQL orders: {after}")

    finally:
        source.close()


if __name__ == "__main__":
    migrate()