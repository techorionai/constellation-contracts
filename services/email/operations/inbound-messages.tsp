using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Email;

/**
 * Operations on inbound messages. Each operation shows only the messages that the service stored and parsed.
 * 3 types of message are not in the list. They are a message that is not parsed yet, a message that the service cannot copy or parse, and a message with the virus verdict `fail`.
 * For these messages, `get`, `getRaw`, and `getAttachment` give 404 `inbound_message_not_found`.
 * The service deletes an inbound message 72 hours after `receivedAt` by default. The period is a setting. After this time, each operation gives 404 `inbound_message_not_found`.
 * Inbound messages have no owner app. Each principal with `email:inbound:read` reads all inbound messages.
 * Audit: `get`, `getRaw`, `getAttachment`, and the first page of `list` (a request with no page token) write an audit entry with the action `email:inbound_message:read`. The entry has the actor, the ID of the inbound message (none for `list`), the operation name, and the result. The entry does not have the content of the message.
 * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
 * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
 */
@route("/v1/inbound-messages")
interface InboundMessages {
  /**
   * List the inbound messages. The list has only the stored and parsed messages. It shows no message with the virus verdict `fail`.
   * The order is `receivedAt` descending, then `id` descending.
   * `receivedFrom` is inclusive. `receivedTo` is exclusive. A `receivedFrom` that is not before `receivedTo` gives 400 `invalid_parameter`.
   * The page token is opaque. A token of another operation or with other filters gives 400 `invalid_page_token`.
   * No filter and no item field has an address or a subject.
   * A request with no page token writes an audit entry with the action `email:inbound_message:read`, the actor, the operation name, and the result. The entry has no ID and no content.
   * The service deletes an inbound message 72 hours after `receivedAt` by default.
   */
  @extension("x-required-scopes", #["email:inbound:read"])
  @list
  @get
  list(...CursorPageParams, ...InboundMessageFilters):
    | EmailOk<InboundMessagePage>
    | EmailTooManyRequests
    | EmailCommonErrors;

  /**
   * Get one inbound message with the headers, the text, the HTML, and the list of attachments.
   * The operation shows only a stored and parsed message. For another message it gives 404 `inbound_message_not_found`.
   * `text` and `html` have a maximum of 2 MiB each, in bytes. The service cuts a longer part at a character boundary, and sets `textTruncated` or `htmlTruncated`. The full part is in the raw message.
   * `html` is content from an unknown sender. A consumer must sanitize it before it shows it.
   * The response can be larger than 4 MiB. A client must set its response size limit.
   * A consumer must not trust `from` if `verdicts.dmarc` is not `pass`.
   * If `verdicts.virus` is not `pass`, the consumer treats the content as not scanned. For example, the consumer does not offer a download, and does not render links or images with no warning.
   * The service deletes an inbound message 72 hours after `receivedAt` by default. After this time, the operation gives 404 `inbound_message_not_found`.
   * The operation writes an audit entry with the action `email:inbound_message:read`, the actor, the ID of the inbound message, the operation name, and the result. The entry does not have the content of the message.
   */
  @extension("x-required-scopes", #["email:inbound:read"])
  @route("/{id}")
  @get
  get(
    /** ID of the inbound message. */
    @path id: ResourceId,
  ):
    | EmailOk<InboundMessage>
    | EmailNotFound
    | EmailTooManyRequests
    | EmailCommonErrors;

  /**
   * Get the raw RFC 5322 bytes of an inbound message.
   * The response has the content type `message/rfc822`, `Content-Disposition: attachment; filename="<id>.eml"`, and `X-Content-Type-Options: nosniff`.
   * If `verdicts.virus` is not `pass`, the consumer treats the content as not scanned. For example, the consumer does not offer a download, and does not render links or images with no warning.
   * The operation shows only a stored and parsed message. For another message it gives 404 `inbound_message_not_found`.
   * The service deletes an inbound message 72 hours after `receivedAt` by default. After this time, the operation gives 404 `inbound_message_not_found`.
   * The operation writes an audit entry with the action `email:inbound_message:read`, the actor, the ID of the inbound message, the operation name, and the result. The entry does not have the content of the message.
   */
  @extension("x-required-scopes", #["email:inbound:read"])
  @route("/{id}/raw")
  @get
  getRaw(
    /** ID of the inbound message. */
    @path id: ResourceId,
  ):
    | InboundRawResponse
    | EmailNotFound
    | EmailTooManyRequests
    | EmailCommonErrors;

  /**
   * Get the decoded bytes of one attachment of an inbound message.
   * The response has the content type `application/octet-stream`, `Content-Disposition: attachment` with the RFC 6266 `filename*` form, and `X-Content-Type-Options: nosniff`.
   * The declared content type of the sender is only in `InboundAttachment.contentType`. A consumer must not use it as the content type of a response.
   * The service does not scan the file in this operation. The virus check result is in `verdicts.virus`. Do not offer the download if `verdicts.virus` is not `pass`.
   * File name rule: the service deletes each path part (all text up to the last `/` or `\`), each control character (`\p{Cc}`), each format character (`\p{Cf}`, for example U+202E), each line or paragraph separator (`\p{Zl}` and `\p{Zp}`), and each `"`.
   * The service removes leading dots and trailing dots and spaces.
   * If no text remains, or the name is only dots or a reserved device name (for example `CON`, `NUL`, or `COM1`), the name is `attachment-<index>`. `filename*` uses the RFC 8187 encoding (`UTF-8''<percent-encoded name>`).
   * The operation shows only a stored and parsed message. For another message it gives 404 `inbound_message_not_found`.
   * An unknown index gives 404 `attachment_not_found`.
   * The service deletes an inbound message 72 hours after `receivedAt` by default. After this time, the operation gives 404 `inbound_message_not_found`.
   * The operation writes an audit entry with the action `email:inbound_message:read`, the actor, the ID of the inbound message, the operation name, and the result. The entry does not have the content of the message.
   */
  @extension("x-required-scopes", #["email:inbound:read"])
  @route("/{id}/attachments/{index}")
  @get
  getAttachment(
    /** ID of the inbound message. */
    @path id: ResourceId,

    /** Index of the attachment. */
    @path
    @minValue(0)
    @maxValue(199)
    index: int32,
  ):
    | InboundAttachmentResponse
    | EmailNotFound
    | EmailTooManyRequests
    | EmailCommonErrors;
}
