import "@typespec/http";
import "./shared.tsp";

using Http;

namespace Constellation.Email;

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
