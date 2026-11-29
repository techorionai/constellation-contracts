import "@typespec/http";

using Http;

using Constellation.Common;

namespace Constellation.Events;

/** A 200 response with the no-store headers. */
model WebhookOk<T> {
  /** Status of the response. */
  @statusCode statusCode: 200;

  ...WebhookNoStoreHeaders;

  /** The body. */
  @body body: T;
}

/** A 201 response with the no-store headers. */
model WebhookCreated<T> {
  /** Status of the response. */
  @statusCode statusCode: 201;

  ...WebhookNoStoreHeaders;

  /** The new resource. */
  @body body: T;
}

/** A 204 response with the no-store headers. */
model WebhookNoContent {
  /** Status of the response. */
  @statusCode statusCode: 204;

  ...WebhookNoStoreHeaders;
}

/** The request is not valid. The response has the no-store headers. */
@error
@friendlyName("WebhookBadRequest")
model WebhookBadRequest {
  ...BadRequest;
  ...WebhookNoStoreHeaders;
}

/** The request has no valid credentials. The response has the no-store headers. */
@error
@friendlyName("WebhookUnauthorized")
model WebhookUnauthorized {
  ...Unauthorized;
  ...WebhookNoStoreHeaders;
}

/** The principal does not have the permission. The response has the no-store headers. */
@error
@friendlyName("WebhookForbidden")
model WebhookForbidden {
  ...Forbidden;
  ...WebhookNoStoreHeaders;
}

/** The webhook endpoint does not exist. The response has the no-store headers. */
@error
@friendlyName("WebhookNotFound")
model WebhookNotFound {
  ...NotFound;
  ...WebhookNoStoreHeaders;
}

/** The request conflicts with the state of the resource. The response has the no-store headers. */
@error
@friendlyName("WebhookConflict")
model WebhookConflict {
  ...Conflict;
  ...WebhookNoStoreHeaders;
}

/** The request is well formed, but the service cannot process its content. The response has the no-store headers. */
@error
@friendlyName("WebhookUnprocessableContent")
model WebhookUnprocessableContent {
  ...UnprocessableContent;
  ...WebhookNoStoreHeaders;
}

/** The client sent too many requests. The response has the no-store headers. */
@error
@friendlyName("WebhookTooManyRequests")
model WebhookTooManyRequests {
  ...TooManyRequests;
  ...WebhookNoStoreHeaders;
}

/** The service has an internal error. The response has the no-store headers. */
@error
@friendlyName("WebhookInternalServerError")
model WebhookInternalServerError {
  ...InternalServerError;
  ...WebhookNoStoreHeaders;
}

/** The service is not available. The response has the no-store headers. */
@error
@friendlyName("WebhookServiceUnavailable")
model WebhookServiceUnavailable {
  ...ServiceUnavailable;
  ...WebhookNoStoreHeaders;
}

/** Errors that most webhook endpoint operations can return. */
alias WebhookCommonErrors =
  | WebhookBadRequest
  | WebhookUnauthorized
  | WebhookForbidden
  | WebhookTooManyRequests
  | WebhookInternalServerError
  | WebhookServiceUnavailable;

/** A 202 response with the no-store headers. */
model WebhookAccepted<T> {
  /** Status of the response. */
  @statusCode statusCode: 202;

  ...WebhookNoStoreHeaders;

  /** The accepted result. */
  @body body: T;
}
