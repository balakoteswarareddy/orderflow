import os
import json
import logging

from azure.storage.blob import BlobClient, ContentSettings
from azure.core.exceptions import ResourceExistsError

logger = logging.getLogger("notification-worker")


def upload_invoice_request(event, credential):

    blob_name = f"order-{event['order_id']}.json"

    payload = json.dumps(
        event,
        indent=2,
        sort_keys=True
    ).encode("utf-8")

    with BlobClient(
        account_url=os.environ["STORAGE_ACCOUNT_URL"],
        container_name=os.environ["STORAGE_CONTAINER"],
        blob_name=blob_name,
        credential=credential,
        retry_total=1,
        connection_timeout=5,
        read_timeout=10
    ) as blob:

        try:
            blob.upload_blob(
                payload,
                overwrite=False,
                content_settings=ContentSettings(
                    content_type="application/json"
                )
            )

            logger.info(
                "Invoice request uploaded: %s",
                blob_name
            )

        except ResourceExistsError:

            existing = json.loads(
                blob.download_blob().readall()
            )

            if existing != event:
                raise ValueError(
                    "Existing invoice request has different data"
                )

            logger.info(
                "Invoice request already exists: %s",
                blob_name
            )