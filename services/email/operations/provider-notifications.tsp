import "@typespec/http";
import "@typespec/openapi";
import "../models";

using Http;
using OpenAPI;

namespace Constellation.Email;

/** Operations for the notifications that an email provider sends to the service. */
@route("/v1/provider-notifications")
interface ProviderNotifications {
  /**
   * Receive one notification from an email provider. A notification is a delivery notice or an inbound notice. An inbound notice is about an inbound message. The path has the provider key of the service configuration.
   * The operation has no bearer token, because a provider does not send one.
   * The service does the checks in this order: the limit of the body size, the rate limit, the provider key, the authenticity, the decode. A step runs only if the earlier steps pass.
   * The service checks the authenticity of each request. The configured provider adapter selects the check method.
   * The service refuses a request that fails the check with 403 `notification_refused`. The problem does not say which check failed.
   * A provider key that the configuration does not have gives the same 403 `notification_refused` as a failed authenticity check. A caller cannot find the configured provider keys.
   * The authenticity check also checks that the notice comes from the configured source of the configured account. The service reads an inbound message only from the configured store location.
   * The service never decodes a body before the authenticity check passes.
   * The service limits the requests for each source IP address and for each provider key. The limit applies before the service reads the body and before the authenticity check. A limited request gives 429 with `Retry-After`.
   * The service refuses a notification that is older than a configured time window. The service keeps the IDs of the notifications that it received for at least that window. A repeated ID gives 204 and changes no state.
   * The operation writes an audit entry with the action `email:provider_notification:receive`, the provider key, the kind of change, the ID of the changed suppression, message, or inbound message, and the result. The actor is `system`. The entry does not have the address in clear text.
   * The service writes a security log entry and a metric for each 403 refusal. They have the provider key and the source IP address.
   * The body is the raw text of the notification. The service reads the request headers from the HTTP request and gives them with the body to the provider adapter.
   * The body has a maximum of 512 KiB, counted in bytes. A larger body gives 413 `content_too_large`.
   * A notification that the service cannot decode gives 400 `invalid_notification`.
   * An inbound notice gives 204 after the service stored the notice. The service reads and parses the inbound message later, and does not block the response.
   * The response is 204 also for a duplicate notification and for a notification that the service ignores.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @useAuth(NoAuth)
  @extension("x-public-operation", true)
  @post
  @route("/{provider}")
  receive(
    @path provider: ProviderKey,
    @header contentType: "text/plain",
    @body body: string,
  ):
    | EmailNoContent
    | EmailBadRequest
    | EmailNotificationRefused
    | EmailContentTooLarge
    | EmailTooManyRequests
    | EmailInternalServerError
    | EmailServiceUnavailable;
}
