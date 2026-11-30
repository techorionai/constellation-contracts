import "@typespec/openapi";
import "@typespec/json-schema";

using TypeSpec.JsonSchema;

namespace Constellation.Email;

/** A UUID in lowercase text form. The pattern is RE2 syntax. */
@friendlyName("EventResourceId")
@pattern("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
@format("uuid")
scalar EventResourceId extends string;

/** Key of the app that sent the message. */
@friendlyName("EventAppKey")
@pattern("^[a-z][a-z0-9_]*$")
@maxLength(32)
scalar EventAppKey extends string;

/**
 * Data of the event `email.message.sent`. The service sent the message to the mail system.
 * It has no address, no subject, and no content.
 */
@jsonSchema
@friendlyName("EmailMessageSentData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailMessageSentData {
  /** ID of the message. */
  messageId: EventResourceId;

  /** Key of the app that sent the message. */
  senderApp: EventAppKey;

  /** Number of recipients that this event is about. */
  @minValue(1)
  @maxValue(50)
  recipientCount: int32;

  /** Number of the send attempt. */
  @minValue(1)
  attempt: int32;
}

/** Data of the event `email.message.failed`. The service did not send the message and does not try again. */
@jsonSchema
@friendlyName("EmailMessageFailedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailMessageFailedData {
  /** ID of the message. */
  messageId: EventResourceId;

  /** Key of the app that sent the message. */
  senderApp: EventAppKey;

  /** Number of recipients that this event is about. */
  @minValue(1)
  @maxValue(50)
  recipientCount: int32;

  /** Number of the last send attempt. */
  @minValue(1)
  attempt: int32;

  /** Reason of the failure. */
  failureCode: EmailFailureCode;
}

/** Data of the event `email.message.suppressed`. The service did not send to the recipients because they are on the suppression list. */
@jsonSchema
@friendlyName("EmailMessageSuppressedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailMessageSuppressedData {
  /** ID of the message. */
  messageId: EventResourceId;

  /** Key of the app that sent the message. */
  senderApp: EventAppKey;

  /** Number of recipients that this event is about. */
  @minValue(1)
  @maxValue(50)
  recipientCount: int32;
}

/**
 * Data of the event `email.message.delivered`. The mail system delivered the message.
 * `recipientCount` is the number of recipients that this one event is about.
 * A notification can be about only some recipients of a message.
 */
@jsonSchema
@friendlyName("EmailMessageDeliveredData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailMessageDeliveredData {
  /** ID of the message. */
  messageId: EventResourceId;

  /** Key of the app that sent the message. */
  senderApp: EventAppKey;

  /** Number of recipients that this event is about. */
  @minValue(1)
  @maxValue(50)
  recipientCount: int32;
}

/**
 * Data of the event `email.message.bounced`. The mail system rejected the message.
 * `bounceType` is `permanent` for a rejection of the 5xx class, `transient` for the 4xx class,
 * and `undetermined` for a rejection with no known class.
 */
@jsonSchema
@friendlyName("EmailMessageBouncedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailMessageBouncedData {
  /** ID of the message. */
  messageId: EventResourceId;

  /** Key of the app that sent the message. */
  senderApp: EventAppKey;

  /** Number of recipients that this event is about. */
  @minValue(1)
  @maxValue(50)
  recipientCount: int32;

  /** Type of the bounce. */
  bounceType: EmailBounceType;
}

/** Data of the event `email.message.complained`. A recipient marked the message as unwanted. */
@jsonSchema
@friendlyName("EmailMessageComplainedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailMessageComplainedData {
  /** ID of the message. */
  messageId: EventResourceId;

  /** Key of the app that sent the message. */
  senderApp: EventAppKey;

  /** Number of recipients that this event is about. */
  @minValue(1)
  @maxValue(50)
  recipientCount: int32;
}

/**
 * Data of the event `email.inbound.received`. The service stored and parsed an inbound message.
 * The service publishes the event only for a message that it stored and parsed, and that has no virus verdict `fail`.
 * The service publishes the event for each virus verdict other than `fail`. A consumer checks `verdicts.virus` after it reads the message.
 * The data has no address, no subject, no header value, no `Message-ID`, and no content.
 * A consumer reads the message with `InboundMessages_get` and the scope `email:inbound:read`.
 */
@jsonSchema
@friendlyName("EmailInboundReceivedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailInboundReceivedData {
  /** ID of the inbound message. */
  inboundMessageId: EventResourceId;

  /** Number of envelope recipients. */
  @minValue(1)
  @maxValue(100)
  recipientCount: int32;

  /** Size of the raw message in bytes. */
  @minValue(0)
  sizeBytes: int64;

  /** Number of attachments. */
  @minValue(0)
  @maxValue(200)
  attachmentCount: int32;

  /** True if the message has a text part. */
  hasText: boolean;

  /** True if the message has an HTML part. */
  hasHtml: boolean;

  /** True if the message has `In-Reply-To` or `References`. */
  isReply: boolean;

  /** True if the header `Auto-Submitted` is present and not `no` (RFC 3834). */
  autoSubmitted: boolean;

  /** The results of the checks. */
  verdicts: InboundVerdicts;
}
