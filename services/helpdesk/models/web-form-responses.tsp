import "@typespec/http";

using Http;
using Constellation.Common;

namespace Constellation.Helpdesk;

/** A web form challenge response with the no-store headers. */
@friendlyName("WebFormChallengeResponse")
model WebFormChallengeResponse {
  /** Status of the response. */
  @statusCode statusCode: 200;

  ...HelpdeskNoStoreHeaders;

  /** The challenge. */
  @body body: WebFormChallenge;
}

/** A web form submission was accepted. The response has no body and has the no-store headers. */
@friendlyName("WebFormAcceptedResponse")
model WebFormAcceptedResponse {
  /** Status of the response. */
  @statusCode statusCode: 202;

  ...HelpdeskNoStoreHeaders;
}

/** The request body is too large. The response has the no-store headers. */
@error
@friendlyName("HelpdeskContentTooLarge")
model HelpdeskContentTooLarge {
  ...ContentTooLarge;
  ...HelpdeskNoStoreHeaders;
}

/** The media type of the request is not supported. The response has the no-store headers. */
@error
@friendlyName("HelpdeskUnsupportedMediaType")
model HelpdeskUnsupportedMediaType {
  ...Problem;
  ...HelpdeskNoStoreHeaders;

  /** Status of the response. */
  @statusCode statusCode: 415;
}
