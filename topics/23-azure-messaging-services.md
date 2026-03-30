# 23. Azure Messaging & Event-Driven Services

## Overview

Azure has three distinct messaging services. Choosing the right one depends on whether you need **messages** (commands/tasks), **events** (notifications), or **streams** (high-throughput telemetry).

| Service | Pattern | Throughput | Ordering | Retention | Use Case |
|---|---|---|---|---|---|
| **Service Bus** | Message broker | Moderate | FIFO (sessions) | Up to 14 days | Reliable command/task routing |
| **Event Grid** | Event routing | Millions/sec | No guarantee | 24 hours | React to Azure resource events |
| **Event Hubs** | Event streaming | Millions/sec | Per-partition | Up to 90 days | Telemetry, log streaming, Kafka |

---

## Azure Service Bus

### Queues vs. Topics/Subscriptions

```
Queue:  Producer → [Queue] → Consumer
        (point-to-point, competing consumers)

Topic:  Producer → [Topic] → [Subscription A] → Consumer A
                           → [Subscription B] → Consumer B
        (publish/subscribe, fan-out)
```

### Key Features

- **Dead-letter queue (DLQ)**: Messages that fail processing or exceed max delivery count are moved to a sub-queue (`$DeadLetterQueue`). Always monitor DLQ size.
- **Sessions**: Guarantee FIFO ordering and exclusive processing for a group of related messages (e.g., all messages for the same order ID).
- **Message lock**: Consumer receives a message and holds a lock (default 60s). Must complete/abandon/dead-letter before lock expires or message reappears.
- **Scheduled messages**: Deliver a message at a future time.
- **Duplicate detection**: Idempotent message IDs; Service Bus discards duplicates within a configurable window.

### CLI Reference

```bash
# Create namespace and queue
az servicebus namespace create -n mybus -g rg-myapp --sku Premium
az servicebus queue create -n orders --namespace-name mybus -g rg-myapp \
  --max-size 1024 \
  --default-message-time-to-live P14D \    # 14 days TTL
  --dead-lettering-on-message-expiration true \
  --max-delivery-count 5                   # move to DLQ after 5 failed attempts

# Send a message (test)
az servicebus queue message send \
  --namespace-name mybus \
  --resource-group rg-myapp \
  --queue-name orders \
  --body '{"orderId":"123","amount":99.99}'

# Peek at DLQ
az servicebus queue message peek \
  --namespace-name mybus \
  --resource-group rg-myapp \
  --queue-name "orders/$DeadLetterQueue" \
  --count 10
```

### Python Example — Send and Receive

```python
from azure.servicebus import ServiceBusClient, ServiceBusMessage
from azure.identity import DefaultAzureCredential

NAMESPACE = "mybus.servicebus.windows.net"
QUEUE     = "orders"

credential = DefaultAzureCredential()

# Send
with ServiceBusClient(NAMESPACE, credential) as client:
    with client.get_queue_sender(QUEUE) as sender:
        msg = ServiceBusMessage(
            body='{"orderId":"123"}',
            message_id="order-123",           # used for duplicate detection
            session_id="customer-456",        # for FIFO sessions
        )
        sender.send_messages(msg)

# Receive (process and complete)
with ServiceBusClient(NAMESPACE, credential) as client:
    with client.get_queue_receiver(QUEUE, max_wait_time=5) as receiver:
        for msg in receiver:
            try:
                process_order(str(msg))
                receiver.complete_message(msg)   # remove from queue
            except Exception:
                receiver.abandon_message(msg)    # return to queue for retry
```

---

## Azure Event Grid

Event Grid is a reactive eventing service. It routes **events** (something happened) from publishers to subscribers. Events are small (<1MB), fire-and-forget, and routed based on event type and subject filters.

### Event Sources (built-in)
- Azure Resource Manager — resource created/deleted/modified
- Azure Blob Storage — blob created/deleted
- Azure Container Registry — image pushed
- Key Vault — certificate near expiry, secret version created
- Service Bus — dead letter threshold reached
- Custom topics — your own application events

### Delivery Targets (subscribers)
- Azure Functions, Logic Apps, Event Hubs, Service Bus, Storage Queue, Webhooks

### Event Structure
```json
{
  "id": "abc123",
  "eventType": "Microsoft.Storage.BlobCreated",
  "subject": "/blobServices/default/containers/images/blobs/photo.jpg",
  "dataVersion": "1.0",
  "metadataVersion": "1",
  "eventTime": "2026-03-30T10:00:00Z",
  "topic": "/subscriptions/.../storageAccounts/mystorage",
  "data": {
    "api": "PutBlob",
    "url": "https://mystorage.blob.core.windows.net/images/photo.jpg",
    "contentType": "image/jpeg",
    "contentLength": 524288
  }
}
```

### Terraform — Subscribe a Function App to Blob events

```hcl
resource "azurerm_eventgrid_event_subscription" "blob_created" {
  name  = "blob-created-subscription"
  scope = azurerm_storage_account.images.id

  event_delivery_schema = "EventGridSchema"
  included_event_types  = ["Microsoft.Storage.BlobCreated"]

  subject_filter {
    subject_begins_with = "/blobServices/default/containers/uploads/"
    subject_ends_with   = ".jpg"   # only JPEG blobs
  }

  azure_function_endpoint {
    function_id = "${azurerm_linux_function_app.processor.id}/functions/ProcessImage"
    max_events_per_batch          = 10
    preferred_batch_size_in_kilobytes = 64
  }

  retry_policy {
    max_delivery_attempts = 30
    event_time_to_live    = 1440   # minutes (24 hours)
  }
}
```

### Dead-Letter for Event Grid

Undeliverable events (subscriber offline, returning 5xx) go to a Storage Blob container after retry exhaustion:
```hcl
dead_letter_identity { type = "SystemAssigned" }
storage_blob_dead_letter_destination {
  storage_account_id          = azurerm_storage_account.dlq.id
  storage_blob_container_name = "event-deadletter"
}
```

---

## Azure Event Hubs

Event Hubs is a high-throughput event **streaming** platform (Apache Kafka-compatible). It retains events for 1–90 days and supports replay.

### Key Concepts

- **Namespace** → **Event Hub** (like a Kafka broker → topic)
- **Partition**: Events in a partition are ordered. Partition count is fixed at creation (can't be reduced). Consumers read from specific partitions.
- **Consumer group**: Independent view of the stream. Multiple consumer groups can read the same stream independently (like Kafka consumer groups).
- **Throughput units (TUs)** / **Processing units (PUs)**: Capacity units. 1 TU = 1 MB/s ingress, 2 MB/s egress.
- **Capture**: Automatically archive events to Blob Storage or Data Lake in Avro format.

### Partition strategy

```
Event Hubs with 4 partitions:
  Partition 0: events for customer region A
  Partition 1: events for customer region B
  Partition 2: events for customer region C
  Partition 3: events for customer region D

Consumer group "analytics-team": reads all 4 partitions
Consumer group "billing-team":   reads all 4 partitions (independent cursor)
```

### Kafka compatibility

Event Hubs exposes a Kafka endpoint — no code changes needed for existing Kafka producers/consumers:
```python
# Standard Kafka producer pointing to Event Hubs
producer = KafkaProducer(
    bootstrap_servers=["myeventhubs.servicebus.windows.net:9093"],
    security_protocol="SASL_SSL",
    sasl_mechanism="PLAIN",
    sasl_plain_username="$ConnectionString",
    sasl_plain_password=connection_string,
)
```

### Event Processor Host (Python)

```python
from azure.eventhub.aio import EventHubConsumerClient
from azure.eventhub.extensions.checkpointstoreblobaio import BlobCheckpointStore
from azure.identity.aio import DefaultAzureCredential

async def on_event(partition_context, event):
    print(f"Partition: {partition_context.partition_id}")
    print(f"Body: {event.body_as_str()}")
    await partition_context.update_checkpoint(event)   # commit offset

checkpoint_store = BlobCheckpointStore(
    blob_account_url="https://mystorage.blob.core.windows.net",
    container_name="eventhub-checkpoints",
    credential=DefaultAzureCredential(),
)

client = EventHubConsumerClient(
    fully_qualified_namespace="myeventhubs.servicebus.windows.net",
    eventhub_name="telemetry",
    consumer_group="$Default",
    checkpoint_store=checkpoint_store,
    credential=DefaultAzureCredential(),
)

async with client:
    await client.receive(on_event=on_event, starting_position="-1")
```

---

## Choosing Between the Three

```
Is ordering and reliable delivery important?
  → Messages are commands (do this thing)?
    → Point-to-point → Service Bus Queue
    → Fan-out (multiple consumers) → Service Bus Topic/Subscription

Is this a notification about something that happened?
  → Low volume, reactive (Azure resource events, Key Vault alerts)?
    → Event Grid
  → High volume, streaming, need replay or Kafka compatibility?
    → Event Hubs
```

---

## Common Interview Questions

<details>
<summary>What is the difference between Service Bus and Event Hubs?</summary>

**Service Bus** is a traditional message broker:
- Designed for reliable **command delivery** — each message is processed once and acknowledged
- Supports complex routing (topics, subscriptions, filters), sessions for ordering, DLQ, scheduled messages
- Consumer holds a lock on the message; must complete or abandon it
- After a message is consumed and completed, it's gone
- Use for: microservice communication, task queues, workflow steps

**Event Hubs** is a streaming platform:
- Designed for **high-throughput event ingestion** (millions of events/second)
- Events are retained for days/weeks and can be replayed
- Multiple consumer groups read independently at their own pace (cursor-based)
- Kafka-compatible — drop-in replacement for Kafka in many scenarios
- Use for: telemetry, log aggregation, clickstream, IoT data pipelines, real-time analytics

The key distinction: Service Bus is about **processing** (each message consumed once, acknowledged, deleted). Event Hubs is about **streaming** (events retained, multiple readers, replay possible).
</details>

<details>
<summary>What is a dead-letter queue and how do you handle it in production?</summary>

A dead-letter queue (DLQ) is a sub-queue where Service Bus moves messages that cannot be delivered after the maximum delivery count, have expired (TTL exceeded), or were explicitly dead-lettered by the consumer.

**In production:**
1. **Monitor DLQ depth**: Alert when DLQ size > 0 (or > threshold for noisy queues). An unmonitored DLQ silently swallows failures.
2. **Include diagnostic info**: When dead-lettering a message in code, include the reason and description so you know why it failed without re-processing it blind.
3. **DLQ processor**: A separate Function App or worker reads the DLQ, logs details, attempts remediation or human review, then either resubmits to the main queue or archives to storage.
4. **Never ignore**: Messages in the DLQ represent lost work — a payment that wasn't processed, an order that wasn't fulfilled.

```python
# Dead-letter with reason
receiver.dead_letter_message(
    msg,
    reason="SchemaValidationFailed",
    error_description=f"Missing required field 'customerId': {str(validation_error)}"
)
```
</details>

<details>
<summary>How does Event Grid retry delivery and what happens when it fails?</summary>

Event Grid retries delivery with **exponential backoff** over up to **24 hours** (configurable). The retry schedule:
- 10 seconds → 30 seconds → 1 minute → 5 minutes → 10 minutes → 30 minutes → 1 hour

A delivery attempt is considered failed if the subscriber returns: a non-2xx HTTP status, times out (30 seconds), or is unreachable.

If all retries are exhausted, the event is either:
- **Dropped** (default) — silently discarded
- **Dead-lettered** to a Storage Blob container (if configured) — retains the event for investigation

**Best practices:**
- Always configure a dead-letter storage container for production subscriptions
- Make subscribers **idempotent** — Event Grid guarantees at-least-once delivery, not exactly-once, so duplicates are possible during retries
- Return 200 quickly from the subscriber endpoint; do real work asynchronously (enqueue to Service Bus, trigger Function)
</details>
