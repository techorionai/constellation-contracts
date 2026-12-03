import "@typespec/http";

using Http;
using Constellation.Common;

namespace Constellation.Helpdesk;

/**
 * Kind of a ticket message.
 * A client must accept an unknown value. A later release can add a value as a MINOR change.
 */
@friendlyName("TicketMessageKind")
union TicketMessageKind {
  "customer_email",
  "customer_web",
  "agent_reply",
}

/**
 * Delivery status of a reply.
 * A client must accept an unknown value. A later release can add a value as a MINOR change.
 */
@friendlyName("TicketMessageDeliveryStatus")
union TicketMessageDeliveryStatus {
  "pending",
  "accepted",
  "sent",
  "failed",
}

/**
 * Reason why the delivery of a reply failed.
 * A client must accept an unknown value. A later release can add a value as a MINOR change.
 */
@friendlyName("TicketReplyFailureCode")
union TicketReplyFailureCode {
  "sender_not_allowed",
  "recipient_suppressed",
  "rejected",
  "expired",
}

/**
 * Type of the principal that wrote a reply.
 * A client must accept an unknown value. A later release can add a value as a MINOR change.
 */
@friendlyName("TicketMessageAuthorType")
union TicketMessageAuthorType {
  "user",
  "agent",
  "service",
  "workflow",
}

/**
 * Safe file name of an attachment.
 * It has no slash, no backslash, no double quote, no control character, no format character, and no line or paragraph separator.
 * It does not start with a dot. It does not end with a dot or a space.
 * The pattern uses Unicode property classes. A client must use it in Unicode mode (the `u` flag in ECMAScript).
 */
@friendlyName("TicketMessageFileName")
@minLength(1)
@maxLength(255)
@pattern("^[^\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}/\\\\\".](?:[^\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}/\\\\\"]*[^\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}/\\\\\". ])?$")
scalar TicketMessageFileName extends string;

/** Metadata of a file that came with a message. The helpdesk does not keep the content. */
@friendlyName("TicketMessageAttachment")
model TicketMessageAttachment {
  /** Safe file name. */
  filename?: TicketMessageFileName;

  /**
   * The content type that the sender declared, in lower case and with no parameter.
   * The value is from an unknown sender. A client must not use it as the content type of a response.
   */
  @minLength(3)
  @maxLength(255)
  @pattern("^[!#$&^_.+0-9a-z-]+/[!#$&^_.+0-9a-z-]+$")
  contentType: string;

  /** Size of the file in bytes. */
  @minValue(0)
  sizeBytes: int64;
}

/**
 * Query parameters of the list of ticket messages. The page size is small, because each `text` can have 262144 characters.
 */
@friendlyName("TicketMessagePageParams")
model TicketMessagePageParams {
  /** Opaque token from `nextPageToken` of the previous page. */
  @query
  @continuationToken
  @maxLength(1024)
  pageToken?: string;

  /** Maximum number of items in the page. */
  @query
  @pageSize
  @minValue(1)
  @maxValue(50)
  pageSize?: int32 = 20;
}

/**
 * A message of a ticket: a message from the customer by email or by the web form, or a reply of an agent.
 * The email address of a web form message is not verified. A person can type any address.
 * The model has no email address and no header value.
 */
@friendlyName("TicketMessage")
model TicketMessage {
  /** ID of the message. */
  id: ResourceId;

  /** ID of the ticket. */
  ticketId: ResourceId;

  /** Kind of the message. */
  kind: TicketMessageKind;

  /** ID of the customer. Only for the kinds `customer_email` and `customer_web`. */
  customerId?: ResourceId;

  /**
   * True if the email checks of the helpdesk verified the sender. Only for the kinds `customer_email` and `customer_web`.
   * For these kinds, the service always sends `senderVerified`. For the kind `customer_web`, the value is always `false`. A client must show a warning unless the value is `true`.
   */
  senderVerified?: boolean;

  /** The `sub` of the principal that wrote the reply. Only for the kind `agent_reply`. */
  @minLength(1)
  @maxLength(255)
  authorId?: string;

  /**
   * Type of the principal that wrote the reply. Only for the kind `agent_reply`.
   * It is `agent` if the principal is an agent or if an agent acts for the user.
   * A reply from before this release has no `authorType`.
   */
  authorType?: TicketMessageAuthorType;

  /** The `sub` of the agent that acted for the user. Only for the kind `agent_reply`. */
  @minLength(1)
  @maxLength(255)
  actId?: string;

  /**
   * Text of the message. It is content from an unknown sender for the kinds `customer_email` and `customer_web`.
   * If an inbound email has no text body, for example an email with only attachments, the service sets `text` to `(no text)`.
   */
  @minLength(1)
  @maxLength(262144)
  text: string;

  /** True if the service cut the text. */
  textTruncated: boolean;

  /** Metadata of the attachments. */
  @maxItems(200)
  attachments: TicketMessageAttachment[];

  /** Delivery status of the reply. Only for the kind `agent_reply`. */
  deliveryStatus?: TicketMessageDeliveryStatus;

  /** Reason of the failure. Only for the delivery status `failed`. */
  failureCode?: TicketReplyFailureCode;

  /** Time when the message was created. */
  createdAt: utcDateTime;
}

/** Request to send a reply to the customer of a ticket. */
@friendlyName("TicketReplyCreate")
model TicketReplyCreate {
  /** Text of the reply. */
  @minLength(1)
  @maxLength(65536)
  text: string;
}

/** One page of ticket messages. */
model TicketMessagePage is CursorPage<TicketMessage>;
