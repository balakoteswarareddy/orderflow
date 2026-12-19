import os
import json
import time
import logging

from blob_uploader import upload_invoice_request

from azure.identity import (
    ClientSecretCredential,
    ManagedIdentityCredential
)

from azure.servicebus import (
    ServiceBusClient,
    ServiceBusReceiveMode
)

from azure.servicebus.exceptions import ServiceBusError

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s"
)

logger = logging.getLogger("notification-worker")


def get_credential():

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

    raise ValueError("Unsupported authentication mode")

def process_message(message, credential):

    event = json.loads(str(message))

    # if event.get("simulate_slow_processing") is True:
        #     logger.info("Simulating slow processing")
        #     time.sleep(75)
    
        # if event.get("simulate_failure") is True:
        #     raise RuntimeError("Simulated notification failure")

    if event["event_type"] != "OrderCreated":
        raise ValueError("Unsupported event type")

    if event["event_version"] != 1:
        raise ValueError("Unsupported event version")

    order_id = event["order_id"]
    product = event["product"]
    quantity = event["quantity"]
    total = event["total"]

    upload_invoice_request(event, credential)

    logger.info(
        "Notification: Order #%s confirmed | "
        "Product=%s | Quantity=%s | Total=INR %s",
        order_id,
        product,
        quantity,
        total
    )


def run():

    credential = get_credential()

    namespace = os.environ["SERVICEBUS_NAMESPACE"]
    queue_name = os.environ["SERVICEBUS_QUEUE"]

    logger.info(
        "Notification worker starting: queue=%s",
        queue_name
    )

    try:
        while True:

            try:
                with ServiceBusClient(
                    fully_qualified_namespace=namespace,
                    credential=credential
                ) as client:

                    with client.get_queue_receiver(
                        queue_name=queue_name,
                        receive_mode=ServiceBusReceiveMode.PEEK_LOCK,
                        prefetch_count=0
                    ) as receiver:

                        logger.info(
                            "Listening for order events"
                        )

                        while True:

                            messages = receiver.receive_messages(
                                max_message_count=1,
                                max_wait_time=5
                            )

                            for message in messages:

                                logger.info(
                                    "Received message_id=%s "
                                    "correlation_id=%s "
                                    "delivery_count=%s",
                                    message.message_id,
                                    message.correlation_id,
                                    message.delivery_count
                                )

                                try:
                                    process_message(message, credential)

                                except (
                                    ValueError,
                                    KeyError,
                                    TypeError
                                ):
                                    logger.error(
                                        "Invalid event: message_id=%s",
                                        message.message_id
                                    )

                                    receiver.dead_letter_message(
                                        message,
                                        reason="InvalidEvent",
                                        error_description=(
                                            "Invalid or unsupported "
                                            "order event"
                                        )
                                    )

                                except Exception as exc:
                                    logger.error(
                                        "Processing failed: %s",
                                        type(exc).__name__
                                    )

                                    receiver.abandon_message(
                                        message
                                    )

                                else:
                                    receiver.complete_message(
                                        message
                                    )

                                    logger.info(
                                        "Message completed: %s",
                                        message.message_id
                                    )

            except ServiceBusError as exc:

                logger.error(
                    "Service Bus connection error: %s",
                    type(exc).__name__
                )

                time.sleep(5)

    finally:
        credential.close()


if __name__ == "__main__":
    run()
