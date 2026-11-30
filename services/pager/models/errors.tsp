import "@typespec/http";

using Http;

using Constellation.Common;

namespace Constellation.Pager;

/** The request is not valid. The response has the no-store headers. */
@error
@friendlyName("PagerBadRequest")
model PagerBadRequest {
  ...BadRequest;
  ...PagerNoStoreHeaders;
}

/** The request has no valid credentials. The response has the no-store headers. */
@error
@friendlyName("PagerUnauthorized")
model PagerUnauthorized {
  ...Unauthorized;
  ...PagerNoStoreHeaders;
}

/**
 * The intake token is not valid. The code is `invalid_intake_token`.
 * The response has the header `WWW-Authenticate: Bearer` and the no-store headers.
 * The problem does not say if the token is unknown, expired, or for another kind of intake.
 */
@error
@friendlyName("PagerUnauthorizedIntake")
model PagerUnauthorizedIntake {
  ...Unauthorized;
  ...PagerNoStoreHeaders;

  /** Challenge. The value is `Bearer` (RFC 6750). */
  @header("WWW-Authenticate") wwwAuthenticate: string;
}

/** The principal does not have the permission. The response has the no-store headers. */
@error
@friendlyName("PagerForbidden")
model PagerForbidden {
  ...Forbidden;
  ...PagerNoStoreHeaders;
}

/** The resource does not exist. The response has the no-store headers. */
@error
@friendlyName("PagerNotFound")
model PagerNotFound {
  ...NotFound;
  ...PagerNoStoreHeaders;
}

/** The request conflicts with the state of the resource. The response has the no-store headers. */
@error
@friendlyName("PagerConflict")
model PagerConflict {
  ...Conflict;
  ...PagerNoStoreHeaders;
}

/** The request body is too large. The response has the no-store headers. */
@error
@friendlyName("PagerContentTooLarge")
model PagerContentTooLarge {
  ...ContentTooLarge;
  ...PagerNoStoreHeaders;
}

/** The media type of the request is not supported. The response has the no-store headers. */
@error
@friendlyName("PagerUnsupportedMediaType")
model PagerUnsupportedMediaType {
  ...Problem;
  ...PagerNoStoreHeaders;

  /** Status of the response. */
  @statusCode statusCode: 415;
}

/** The request is well formed, but the service cannot process its content. The response has the no-store headers. */
@error
@friendlyName("PagerUnprocessableContent")
model PagerUnprocessableContent {
  ...UnprocessableContent;
  ...PagerNoStoreHeaders;
}

/** The client sent too many requests. The response has the no-store headers. */
@error
@friendlyName("PagerTooManyRequests")
model PagerTooManyRequests {
  ...TooManyRequests;
  ...PagerNoStoreHeaders;
}

/** The service has an internal error. The response has the no-store headers. */
@error
@friendlyName("PagerInternalServerError")
model PagerInternalServerError {
  ...InternalServerError;
  ...PagerNoStoreHeaders;
}

/** The service is not available. The response has the no-store headers. */
@error
@friendlyName("PagerServiceUnavailable")
model PagerServiceUnavailable {
  ...ServiceUnavailable;
  ...PagerNoStoreHeaders;
}

/** Errors that most pager operations can return. Each operation also declares 429. */
alias PagerCommonErrors =
  | PagerBadRequest
  | PagerUnauthorized
  | PagerForbidden
  | PagerTooManyRequests
  | PagerInternalServerError
  | PagerServiceUnavailable;
