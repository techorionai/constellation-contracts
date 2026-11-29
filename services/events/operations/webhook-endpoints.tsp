using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Events;

/**
 * Operations on webhook endpoints. The service sends the selected events to the URL of each enabled endpoint.
 * The delivery rules are in `docs/conventions.md`, section "Outgoing webhooks".
 * The routes have one wildcard for each path segment, so the Go `net/http` router accepts them.
 * Each response of these operations, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`,
 * because the URL can hold a token of the receiver.
 * Each operation needs a token with the single audience `events`. An array of audiences, even `["events"]`, gives 401.
 * Each operation that writes (create, update, delete, enable, disable, rotateSecret) writes an audit entry.
 * A 403 writes an entry with the result `denied`. A 422 writes an entry with the result `invalid`.
 * No audit entry, log record, span, metric label, or error body has the URL, the secret, or the previous secret.
 * Error code of `ServiceUnavailable` for all operations: `unavailable`. It has `Retry-After` when the database is not available.
 */
@route("/v1/webhook-endpoints")
interface WebhookEndpoints {
  /**
   * Create an endpoint. It is enabled. The response is 201 and has the `secret`. The service shows the secret only once.
   * The secret has the form `whsec_` and the standard base64 of 32 random bytes.
   * Error codes of `UnprocessableContent`: `invalid_webhook_url` (`/url`) for a URL that is not an absolute URL,
   * has a scheme other than `https` (or `http` when the operator allows it), has user info or a fragment, or has more than 2048 characters.
   * `webhook_url_refused` (`/url`) for an IP literal in a refused range, or for the name `localhost` or a name under `.localhost`.
   * The service accepts `localhost` and names under `.localhost` only when `127.0.0.1` is in the operator allow list.
   * The service checks the address again at each connection, as "Address rules" in `docs/conventions.md` says.
   * A host that is not a DNS name or a canonical IP literal gives 422 `invalid_webhook_url`.
   * `unknown_event_type` (`/eventTypes/<i>`) for a type that is not in the catalog.
   * `invalid_filter` (`/filter`) for a CEL filter that does not compile. The `FieldError.message` has the compiler message with a maximum of 512 characters.
   * `limit_exceeded` for more endpoints than the maximum. `validation_failed` for other errors.
   * The operation writes an audit entry with the action `events:webhook_endpoint:create`.
   * A 403 writes an entry with the result `denied`. A 422 writes an entry with the result `invalid`.
   * The entries have no secret and no URL.
   * The service publishes the event `events.webhook_endpoint.created`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:write"])
  @post
  create(@body endpoint: WebhookEndpointCreate):
    | WebhookCreated<WebhookEndpointWithSecret>
    | WebhookUnprocessableContent
    | WebhookCommonErrors;

  /**
   * List the endpoints in the order of `createdAt` descending, then `id` descending. Each item has the `url` but not the secret.
   * A bad page token gives 400 `invalid_page_token`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:read"])
  @list
  @get
  list(...CursorPageParams):
    | WebhookOk<WebhookEndpointPage>
    | WebhookCommonErrors;

  /**
   * Get one endpoint. It does not have the secret. It has the `url`, which can hold a token of the receiver.
   * An `{id}` value that does not exist gives 404 `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:read"])
  @route("/{id}")
  @get
  get(
    /** ID of the endpoint. */
    @path id: ResourceId,
  ): WebhookOk<WebhookEndpoint> | WebhookNotFound | WebhookCommonErrors;

  /**
   * Change an endpoint. A field that is not in the body does not change. `null` for `description` or `filter` deletes the value.
   * The error codes of `UnprocessableContent` are the codes of `create`.
   * An update with no real change gives 200, writes no audit entry, and writes no event.
   * A change writes an audit entry with the action `events:webhook_endpoint:update` and the names of the changed fields.
   * It publishes the event `events.webhook_endpoint.updated`. A 403 writes an entry with the result `denied`. A 422 writes an entry with the result `invalid`.
   * The entries have no secret and no URL.
   * Error code of `NotFound`: `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:write"])
  @route("/{id}")
  @patch
  update(
    /** ID of the endpoint. */
    @path id: ResourceId,

    @body update: WebhookEndpointUpdate,
  ):
    | WebhookOk<WebhookEndpoint>
    | WebhookNotFound
    | WebhookUnprocessableContent
    | WebhookCommonErrors;

  /**
   * Delete an endpoint and its deliveries.
   * The operation writes an audit entry with the action `events:webhook_endpoint:delete`. A 403 writes an entry with the result `denied`.
   * It publishes the event `events.webhook_endpoint.deleted`.
   * Error code of `NotFound`: `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:write"])
  @route("/{id}")
  @delete
  delete(
    /** ID of the endpoint. */
    @path id: ResourceId,
  ): WebhookNoContent | WebhookNotFound | WebhookCommonErrors;

  /**
   * Enable an endpoint. This also clears `disabledReason`, `disabledAt`, and `failingSince`. An enabled endpoint stays enabled (200, no change).
   * The operation writes an audit entry with the action `events:webhook_endpoint:enable`. A 403 writes an entry with the result `denied`.
   * It publishes the event `events.webhook_endpoint.enabled`.
   * Error code of `NotFound`: `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:write"])
  @route("/{id}/enable")
  @post
  enable(
    /** ID of the endpoint. */
    @path id: ResourceId,
  ): WebhookOk<WebhookEndpoint> | WebhookNotFound | WebhookCommonErrors;

  /**
   * Disable an endpoint. `disabledReason` is `admin`. The service stops new deliveries to it. A disabled endpoint stays disabled (200, no change).
   * The operation writes an audit entry with the action `events:webhook_endpoint:disable`. A 403 writes an entry with the result `denied`.
   * It publishes the event `events.webhook_endpoint.disabled` with the reason `admin`.
   * Error code of `NotFound`: `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:write"])
  @route("/{id}/disable")
  @post
  disable(
    /** ID of the endpoint. */
    @path id: ResourceId,
  ): WebhookOk<WebhookEndpoint> | WebhookNotFound | WebhookCommonErrors;

  /**
   * Make a new secret. The response has the new `secret`. The service shows it only once.
   * During the grace time (default 24 hours), the service signs with the new and the old secret. `previousSecretExpiresAt` gives the end.
   * The operation writes an audit entry with the action `events:webhook_endpoint:rotate_secret`. The entry has no secret.
   * A 403 writes an entry with the result `denied`.
   * It publishes the event `events.webhook_endpoint.secret_rotated`.
   * Error code of `NotFound`: `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_endpoint:write"])
  @route("/{id}/rotate-secret")
  @post
  rotateSecret(
    /** ID of the endpoint. */
    @path id: ResourceId,
  ):
    | WebhookOk<WebhookEndpointWithSecret>
    | WebhookNotFound
    | WebhookCommonErrors;
}
