import "@typespec/http";
import "@typespec/openapi";
import "../models";

using Http;
using OpenAPI;

namespace Constellation.Pager;

/** Operations that an external system calls to send alerts to the pager. */
@route("/v1/intake")
interface GrafanaIntake {
  /**
   * Receive the webhook of a Grafana contact point. The body is JSON (payload `version` `"1"`).
   * The operation has no platform token. The service reads `Authorization: Bearer <token>` from the HTTP request. The token is the intake token of an alert source. It selects the alert source.
   * The service does the checks in this order: (1) The body size, a maximum of 1 MiB, else 413 `content_too_large`. (2) The rate limit for each client IP address, else 429. (3) The token, else 401 `invalid_intake_token` with `WWW-Authenticate: Bearer`.
   * (4) The rate limit for each alert source, else 429. (5) The media type `application/json`, else 415. (6) The decode, else 400 `invalid_alert_payload`. (7) `version` is `"1"`, else 422 `unsupported_payload_version`. (8) A maximum of 100 alerts, else 422 `too_many_alerts`.
   * A step runs only if the earlier steps pass. The service decodes the body only after the token check.
   * The kind of the alert source must be `grafana`. A token of a source of another kind gives the same 401 `invalid_intake_token`.
   * The problem of 401 does not say if the token is unknown, expired, or for another kind. The service writes a security log entry and a metric with the reason for each 401. The reason is only a code: `unknown`, `expired`, or `wrong_kind`. It writes no audit entry. The token, its hash, and the `Authorization` header value are not in logs, spans, metrics, or error bodies.
   * An accepted request writes the audit entries `pager:alert:trigger` and `pager:alert:resolve` with the actor `system`. Each of these entries has the ID of the alert source and `token: current` or `token: previous`.
   * The service reads only `version`, and for each alert `status`, `labels`, `annotations`, `startsAt`, `endsAt`, `fingerprint`, `generatorURL`, `dashboardURL`, `panelURL`, and `silenceURL`. Other fields are ignored.
   * The response is 204. Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @useAuth(NoAuth)
  @extension("x-public-operation", true)
  @route("/grafana")
  @post
  receive(
    @header contentType: "application/json",
    @body payload: GrafanaWebhookPayload,
  ):
    | PagerNoContent
    | PagerBadRequest
    | PagerUnauthorizedIntake
    | PagerContentTooLarge
    | PagerUnsupportedMediaType
    | PagerUnprocessableContent
    | PagerTooManyRequests
    | PagerInternalServerError
    | PagerServiceUnavailable;
}
