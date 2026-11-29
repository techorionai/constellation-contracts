using Constellation.Common;

namespace Constellation.Email;

/**
 * Text of a decoded header (RFC 2047), for example a subject or a display name.
 * It has no control character, no format character (for example U+200B or U+202E), and no line or paragraph separator.
 * The pattern uses Unicode property classes. A client must use it in Unicode mode (the `u` flag in ECMAScript). It then gives the same result as Go RE2.
 */
@friendlyName("InboundHeaderText")
@minLength(1)
@maxLength(998)
@pattern("^[^\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}]+$")
scalar InboundHeaderText extends string;

/**
 * Safe file name of an attachment.
 * It has no slash, no backslash, no double quote, no control character, no format character, and no line or paragraph separator.
 * It does not start with a dot. It does not end with a dot or a space.
 * The name is never `.` or `..`, and never a reserved device name (for example `CON`, `NUL`, or `COM1`). The pattern does not check the device names. The service does.
 * The pattern uses Unicode property classes. A client must use it in Unicode mode (the `u` flag in ECMAScript).
 */
@friendlyName("InboundFileName")
@minLength(1)
@maxLength(255)
@pattern("^[^\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}/\\\\\".](?:[^\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}/\\\\\"]*[^\\p{Cc}\\p{Cf}\\p{Zl}\\p{Zp}/\\\\\". ])?$")
scalar InboundFileName extends string;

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

  /**
   * Safe file name. The service deletes each path part, each control character, each format character, each line or paragraph separator, and each double quote.
   * It removes leading dots and trailing dots and spaces. If no text remains, or the name is only dots or a reserved device name, the service uses `attachment-<index>`.
   */
  filename?: InboundFileName;

  /**
   * The content type that the sender declared, in lower case and with no parameter.
   * The value is from an unknown sender. A consumer must not use it as the content type of a response.
   */
  @minLength(3)
  @maxLength(255)
  @pattern("^[!#$&^_.+0-9a-z-]+/[!#$&^_.+0-9a-z-]+$")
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

  /** The `Message-ID` header. It can have a host name or the address of a person. */
  messageIdHeader?: MessageIdText;

  /** The `In-Reply-To` header. It can have a host name or the address of a person. */
  inReplyTo?: MessageIdText;

  /** The IDs of the `References` header. They can have a host name or the address of a person. */
  @maxItems(100)
  references?: MessageIdText[];

  /** True if the header `Auto-Submitted` is present and not `no` (RFC 3834). */
  autoSubmitted: boolean;

  /** The results of the checks. */
  verdicts: InboundVerdicts;

  /** Size of the raw message in bytes. */
  @minValue(0)
  sizeBytes: int64;

  /** The text part as UTF-8. A maximum of 2 MiB in bytes. The number of characters is never more than the number of bytes, so the schema limit is 2097152 characters. */
  @maxLength(2097152)
  text?: string;

  /** The HTML part as UTF-8. A maximum of 2 MiB in bytes. The content is from an unknown sender. A consumer must sanitize it before it shows it. */
  @maxLength(2097152)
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
