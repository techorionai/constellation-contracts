import "@typespec/http";

using Http;

using Constellation.Common;

namespace Constellation.Email;

/** Text of a decoded header (RFC 2047), for example a subject or a display name. It has no control character. */
@friendlyName("InboundHeaderText")
@minLength(1)
@maxLength(998)
@pattern("^[^\\x00-\\x1F\\x7F]+$")
scalar InboundHeaderText extends string;

/** Result of one check. `none` means no check. `unavailable` means that the check failed to run. */
@friendlyName("InboundVerdict")
union InboundVerdict {
  "pass",
  "fail",
  "gray",
  "none",
  "unavailable",
}

/** The results of the checks of an inbound message. A consumer must not trust a `From` address if `dmarc` is not `pass`. */
@friendlyName("InboundVerdicts")
model InboundVerdicts {
  /** Result of the spam check. */
  spam: InboundVerdict;

  /** Result of the virus check. */
  virus: InboundVerdict;

  /** Result of the SPF check. */
  spf: InboundVerdict;

  /** Result of the DKIM check. */
  dkim: InboundVerdict;

  /** Result of the DMARC check. */
  dmarc: InboundVerdict;
}

/** A mailbox of an inbound message header. */
@friendlyName("InboundAddress")
model InboundAddress {
  /** The email address. */
  address: EmailAddress;

  /** The display name. */
  name?: InboundHeaderText;
}

/** A file attached to an inbound message. */
@friendlyName("InboundAttachment")
model InboundAttachment {
  /** Index of the attachment in the order of the MIME parts. Use it with `InboundMessages_getAttachment`. */
  @minValue(0)
  @maxValue(199)
  index: int32;

  /** Safe file name. The service deletes each path part, each control character, and each double quote. */
  filename?: InboundHeaderText;

  /** The content type that the sender declared. The download response does not use it. */
  @minLength(1)
  @maxLength(255)
  contentType: string;

  /** Decoded size in bytes. */
  @minValue(0)
  sizeBytes: int64;

  /** The `Content-ID` of the part. */
  contentId?: InboundHeaderText;

  /** True for `Content-Disposition: inline` with a `Content-ID`. */
  inline: boolean;
}

/** An inbound message that the service stored and parsed. */
@friendlyName("InboundMessage")
model InboundMessage {
  /** ID of the inbound message. */
  id: ResourceId;

  /** Time when the service received the message. */
  receivedAt: utcDateTime;

  /** The envelope recipients. */
  @minItems(1)
  @maxItems(100)
  recipients: EmailAddress[];

  /** The mailboxes of the `From` header. The list is empty if the message has no valid `From` mailbox. */
  @maxItems(100)
  from: InboundAddress[];

  /** The mailboxes of the `Sender` header. */
  @maxItems(100)
  sender?: InboundAddress[];

  /** The mailboxes of the `Reply-To` header. */
  @maxItems(100)
  replyTo?: InboundAddress[];

  /** The mailboxes of the `To` header. */
  @maxItems(100)
  to?: InboundAddress[];

  /** The mailboxes of the `Cc` header. */
  @maxItems(100)
  cc?: InboundAddress[];

  /** The decoded subject. */
  subject?: InboundHeaderText;

  /** The time of the `Date` header. */
  date?: utcDateTime;

  /** The `Message-ID` header. */
  messageIdHeader?: MessageIdText;

  /** The `In-Reply-To` header. */
  inReplyTo?: MessageIdText;

  /** The IDs of the `References` header. */
  @maxItems(100)
  references?: MessageIdText[];

  /** True if the header `Auto-Submitted` is present and not `no` (RFC 3834). */
  autoSubmitted: boolean;

  /** The results of the checks. */
  verdicts: InboundVerdicts;

  /** Size of the raw message in bytes. */
  @minValue(0)
  sizeBytes: int64;

  /** The text part as UTF-8. A maximum of 2 MiB in bytes. */
  text?: string;

  /** The HTML part as UTF-8. A maximum of 2 MiB in bytes. The content is from an unknown sender. A consumer must sanitize it before it shows it. */
  html?: string;

  /** True if the service cut `text`. The full part is in the raw message. */
  textTruncated: boolean;

  /** True if the service cut `html`. The full part is in the raw message. */
  htmlTruncated: boolean;

  /** The attachments. */
  @maxItems(200)
  attachments: InboundAttachment[];
}

/** An item of the list of inbound messages. It has no address and no subject. */
@friendlyName("InboundMessageSummary")
model InboundMessageSummary {
  /** ID of the inbound message. */
  id: ResourceId;

  /** Time when the service received the message. */
  receivedAt: utcDateTime;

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

  /** True if the message has `In-Reply-To` or `References`. */
  isReply: boolean;

  /** True if the header `Auto-Submitted` is present and not `no` (RFC 3834). */
  autoSubmitted: boolean;

  /** The results of the checks. */
  verdicts: InboundVerdicts;
}

/** A page of inbound messages. */
@friendlyName("InboundMessagePage")
model InboundMessagePage is CursorPage<InboundMessageSummary>;

/** Filters of the list of inbound messages. */
@friendlyName("InboundMessageFilters")
model InboundMessageFilters {
  /** Show only messages with `receivedAt` at or after this time. */
  @query receivedFrom?: utcDateTime;

  /** Show only messages with `receivedAt` before this time. */
  @query receivedTo?: utcDateTime;
}

/** The raw RFC 5322 message. */
@friendlyName("InboundRawResponse")
model InboundRawResponse {
  /** Status of the response. */
  @statusCode statusCode: 200;

  /** Media type of the response. */
  @header contentType: "message/rfc822";

  /** The value is `attachment; filename="<id>.eml"`. */
  @header("Content-Disposition") contentDisposition: string;

  /** The browser must not guess the media type. */
  @header("X-Content-Type-Options") contentTypeOptions: "nosniff";

  ...EmailNoStoreHeaders;

  /** The raw bytes of the message. */
  @body body: bytes;
}

/** The decoded bytes of an attachment. */
@friendlyName("InboundAttachmentResponse")
model InboundAttachmentResponse {
  /** Status of the response. */
  @statusCode statusCode: 200;

  /** Media type of the response. It is always `application/octet-stream`. */
  @header contentType: "application/octet-stream";

  /** The value is `attachment` with the RFC 6266 `filename*` form and the RFC 8187 encoding. */
  @header("Content-Disposition") contentDisposition: string;

  /** The browser must not guess the media type. */
  @header("X-Content-Type-Options") contentTypeOptions: "nosniff";

  ...EmailNoStoreHeaders;

  /** The decoded bytes of the attachment. */
  @body body: bytes;
}
