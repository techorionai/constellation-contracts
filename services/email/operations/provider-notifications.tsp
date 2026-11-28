import "@typespec/http";
import "../models";

using Http;

namespace Constellation.Email;

/** Operations for the notifications that an email provider sends to the service. */
@route("/v1/provider-notifications")
interface ProviderNotifications {
  /**
   * Receive one notification from an email provider. The path has the provider key of the service configuration.
   * The operation has no bearer token, because a provider does not send one.
   * The service checks the authenticity of each request. The configured provider adapter selects the check method.
   * The service refuses a request that fails the check with 403 `notification_refused`. The problem does not say which check failed.
   * The body is the raw text of the notification. The service reads the request headers from the HTTP request and gives them with the body to the provider adapter.
   * The body has a maximum of 512 KiB, counted in bytes. A larger body gives 413 `content_too_large`.
   * A notification that the service cannot decode gives 400 `invalid_notification`.
   * A provider key that the configuration does not have gives 404 `provider_not_configured`.
   * The response is 204 also for a duplicate notification and for a notification that the service ignores.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @useAuth(NoAuth)
  @post
  @route("/{provider}")
  receive(
    @path provider: ProviderKey,
    @header contentType: "text/plain",
    @body body: string,
  ):
    | EmailNoContent
    | EmailBadRequest
    | EmailForbidden
    | EmailNotFound
    | EmailContentTooLarge
    | EmailTooManyRequests
    | EmailInternalServerError
    | EmailServiceUnavailable;
}
