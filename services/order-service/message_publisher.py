import os
import json
import logging
from functools import lru_cache
from datetime import datetime, timezone

from azure.identity import (
    ClientSecretCredential,
    ManagedIdentityCredential
)

from azure.servicebus import (
    ServiceBusClient,
    ServiceBusMessage
)

logger = logging.getLogger("uvicorn.error")


@lru_cache(maxsize=1)
def get_servicebus_credential():

    mode = os.environ["SERVICEBUS_AUTH_MODE"]

    if mode == "service-principal":
        return ClientSecretCredential(
            tenant_id=os.environ["AZURE_TENANT_ID"],
            client_id=os.environ["AZURE_CLIENT_ID"],
            client_secret=os.environ["AZURE_CLIENT_SECRET"]
        )

    if mode == "managed-identity":
        return ManagedIdentityCredential(
            client_id=os.getenv("AZURE_CLIENT_ID") or None
        )

    raise ValueError(
        f"Unsupported Service Bus auth mode: {mode}"
    )


def publish_order_created(
    order_id: int,
    product: str,
    quantity: int,
    total: int
):

    event = {
        "event_type": "OrderCreated",
        "event_version": 1,
        "order_id": order_id,
        "product": product,
        "quantity": quantity,
        "total": total,
        "occurred_at": datetime.now(
            timezone.utc
        ).isoformat()
    }

    message = ServiceBusMessage(
        json.dumps(event),
        message_id=f"order-created-{order_id}",
        correlation_id=str(order_id),
        subject="OrderCreated",
        content_type="application/json"
    )

    with ServiceBusClient(
        fully_qualified_namespace=os.environ[
            "SERVICEBUS_NAMESPACE"
        ],
        credential=get_servicebus_credential(),
        retry_total=1
    ) as client:

        with client.get_queue_sender(
            queue_name=os.environ["SERVICEBUS_QUEUE"]
        ) as sender:

            sender.send_messages(
                message,
                timeout=10
            )

    logger.info(
        "OrderCreated published: order_id=%s",
        order_id
    )