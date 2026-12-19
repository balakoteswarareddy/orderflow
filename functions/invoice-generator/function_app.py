import os
import json
import logging

import azure.functions as func

from functools import lru_cache
from urllib.parse import urlparse, unquote

from azure.identity import ManagedIdentityCredential
from azure.storage.blob import BlobServiceClient
from azure.storage.blob import ContentSettings
from azure.core.exceptions import ResourceExistsError

from invoice_generator import generate_invoice


app = func.FunctionApp()


@lru_cache(maxsize=1)
def get_blob_service():

    return BlobServiceClient(
        account_url=os.environ["STORAGE_ACCOUNT_URL"],
        credential=ManagedIdentityCredential()
    )


@app.function_name(name="GenerateInvoice")
@app.event_grid_trigger(arg_name="event")
def generate_invoice_function(
    event: func.EventGridEvent
):

    logging.info(
        "Event received: id=%s type=%s",
        event.id,
        event.event_type
    )

    if event.event_type != "Microsoft.Storage.BlobCreated":
        return

    data = event.get_json()

    blob_url = urlparse(data["url"])

    expected_url = urlparse(
        os.environ["STORAGE_ACCOUNT_URL"]
    )

    if (
        blob_url.scheme != "https"
        or blob_url.netloc != expected_url.netloc
    ):
        raise ValueError("Unexpected storage endpoint")

    input_container = os.environ["INPUT_CONTAINER"]
    output_container = os.environ["OUTPUT_CONTAINER"]

    container, blob_name = unquote(
        blob_url.path
    ).lstrip("/").split("/", 1)

    if container != input_container:
        return

    if not blob_name.endswith(".json"):
        return

    storage = get_blob_service()

    input_blob = storage.get_blob_client(
        container=input_container,
        blob=blob_name
    )

    order = json.loads(
        input_blob.download_blob().readall()
    )

    if order["event_type"] != "OrderCreated":
        raise ValueError("Unsupported event type")

    if order["event_version"] != 1:
        raise ValueError("Unsupported event version")

    order_id = order["order_id"]

    if not isinstance(order_id, int) or order_id <= 0:
        raise ValueError("Invalid order ID")

    invoice_name = f"order-{order_id}.pdf"

    invoice_bytes = generate_invoice(order)

    output_blob = storage.get_blob_client(
        container=output_container,
        blob=invoice_name
    )

    try:
        output_blob.upload_blob(
            invoice_bytes,
            overwrite=False,
            content_settings=ContentSettings(
                content_type="application/pdf"
            )
        )

        logging.info(
            "Invoice generated: %s order_id=%s",
            invoice_name,
            order_id
        )

    except ResourceExistsError:

        logging.info(
            "Invoice already exists: %s",
            invoice_name
        )