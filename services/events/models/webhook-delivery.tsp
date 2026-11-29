import "@typespec/http";
import "@typespec/json-schema";

using Http;
using Constellation.Common;

namespace Constellation.Events;

/** Status of a delivery. `pending`: waits for a send. `sending`: a send is in progress. `succeeded`: the receiver gave 2xx. `dead`: the service stopped the retries. */
@friendlyName("WebhookDeliveryStatus")
union WebhookDeliveryStatus {
  "pending",
  "sending",
  "succeeded",
  "dead",
}

/** Kind of the last error of a delivery. */
@friendlyName("WebhookErrorKind")
union WebhookErrorKind {
  "timeout",
  "connection",
  "address_refused",
  "tls",
  "redirect",
  "http_status",
  "endpoint_disabled",
  "max_age",
}

/** What started an attempt. */
@friendlyName("WebhookAttemptTrigger")
union WebhookAttemptTrigger {
  "auto",
  "replay",
}

/** One delivery of one event to one endpoint. It has no response body of the receiver. */
@friendlyName("WebhookDelivery")
model WebhookDelivery {
  /** ID of the delivery. */
  id: ResourceId;

  /** ID of the endpoint. */
  endpointId: ResourceId;

  /** Value of the header `webhook-id`: `msg_` and the UUID of the message. */
  @pattern("^msg_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
  messageId: string;

  /** ID of the event (`id` of the CloudEvent). */
  @minLength(1)
  @maxLength(128)
  eventId: string;

  /** `source` of the event. */
  @minLength(1)
  @maxLength(256)
  eventSource: string;

  /** Type of the event. */
  eventType: EventType;

  /** Time of the event. */
  eventTime: utcDateTime;

  /** Status of the delivery. */
  status: WebhookDeliveryStatus;

  /** Count of the attempts. */
  @minValue(0)
  attemptCount: int32;

  /** Time of the next attempt. Absent if no attempt is planned. */
  nextAttemptAt?: utcDateTime;

  /** HTTP status of the last attempt. Absent if the last attempt had no response. */
  @minValue(100)
  @maxValue(599)
  lastStatusCode?: int32;

  /** Kind of the error of the last attempt. Absent if the last attempt had no error. */
  lastErrorKind?: WebhookErrorKind;

  /** Time of creation. */
  createdAt: utcDateTime;

  /** Time at which the delivery became `succeeded` or `dead`. Absent while the delivery is open. */
  completedAt?: utcDateTime;
}

/** One attempt of a delivery. */
@friendlyName("WebhookAttempt")
model WebhookAttempt {
  /** Number of the attempt, from 1. */
  @minValue(1)
  number: int32;

  /** Start time of the attempt. */
  startedAt: utcDateTime;

  /** Duration in milliseconds. */
  @minValue(0)
  durationMs: int32;

  /** HTTP status. Absent if the attempt had no response. */
  @minValue(100)
  @maxValue(599)
  statusCode?: int32;

  /** Kind of the error. Absent if the attempt had no error. */
  errorKind?: WebhookErrorKind;

  /** What started the attempt. */
  trigger: WebhookAttemptTrigger;
}

/** A delivery with its attempts and the event. It has no response body of the receiver. */
@friendlyName("WebhookDeliveryDetail")
model WebhookDeliveryDetail {
  ...WebhookDelivery;

  /** The attempts, a maximum of 100. */
  @maxItems(100)
  attempts: WebhookAttempt[];

  /**
   * The event as the service sends it. It has the `data` of the event, which can hold personal data.
   * A holder of `events:webhook_delivery:read` gets the `data` of each event of the endpoint.
   */
  event: CloudEventEnvelope;
}

/** Filters of the list of deliveries. */
@friendlyName("WebhookDeliveryFilters")
model WebhookDeliveryFilters {
  /** Show only deliveries with this status. */
  @query status?: WebhookDeliveryStatus;

  /** Show only deliveries with `createdAt` at or after this time (inclusive). It filters `createdAt`. */
  @query from?: utcDateTime;

  /** Show only deliveries with `createdAt` before this time (exclusive). It filters `createdAt`. */
  @query to?: utcDateTime;
}

/** One page of deliveries. */
model WebhookDeliveryPage is CursorPage<WebhookDelivery>;

/** Statuses that a range replay can select. */
@friendlyName("WebhookReplayStatus")
union WebhookReplayStatus {
  "dead",
  "succeeded",
}

/** Request to replay the deliveries of a time range. */
@friendlyName("WebhookReplayRange")
model WebhookReplayRange {
  /** Start of the range. It is inclusive. It filters `createdAt`. */
  from: utcDateTime;

  /** End of the range. It is exclusive. It filters `createdAt`. */
  to: utcDateTime;

  /** Statuses to replay. */
  @minItems(1)
  @maxItems(2)
  @TypeSpec.JsonSchema.uniqueItems
  statuses?: WebhookReplayStatus[] = #["dead"];
}

/** Result of a range replay. */
@friendlyName("WebhookReplayResult")
model WebhookReplayResult {
  /** Count of the deliveries that the service set to `pending`. */
  @minValue(0)
  count: int32;
}
