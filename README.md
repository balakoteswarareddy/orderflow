# OrderFlow — v1
A small learning application with a browser UI, REST API and SQLite persistence. No cloud account required to run locally.

## Application contract
- Runtime: Python 3.10+; standard library only.
- Local smoke test: `python app.py`, then visit http://127.0.0.1:8000.
- WSGI entrypoint: `app:application`. The built-in server is for testing, not production.
- Environment variables: HOST (default 127.0.0.1), PORT (8000), DB_PATH (data/orders.db).
- GET / : web UI
- GET /health : liveness
- GET /ready : database readiness
- GET /api/products : catalog
- GET /api/orders : list orders
- POST /api/orders : JSON e.g. {"product":"Mouse","quantity":2}; 201 on success, 400 invalid input.

SQLite is intentionally local and single-instance for this milestone. There is no authentication; deploy only in a restricted lab with synthetic data. Use a production WSGI server for the VM deployment. Deployment artifacts are intentionally absent: write them yourself.
