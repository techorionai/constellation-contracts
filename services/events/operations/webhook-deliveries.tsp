using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Events;

/**
 * Operations on the deliveries of a webhook endpoint (the delivery log).
 * No field has the response body of the receiver, because the service does not keep it.
 * A delivery of another endpoint, of a deleted endpoint, or after the retention period (default 7 days) is not in the log.
 * Each response of these operations, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`,
 * because the `get` operation returns the full event with its `data`.
 * Each operation needs a token with the single audience `events`. An array of audiences, even `["events"]`, gives 401.
 * Each replay operation writes an audit entry. A 403 writes an entry with the result `denied`. A 422 writes an entry with the result `invalid`.
 * No audit entry, log record, span, metric label, or error body has the URL of the endpoint or the secret.
 * Error code of `ServiceUnavailable` for all operations: `unavailable`. It has `Retry-After` when the database is not available.
 */
@route("/v1/webhook-endpoints/{id}/deliveries")
interface WebhookDeliveries {
  /**
   * List the deliveries of an endpoint in the order of `createdAt` descending, then `id` descending.
   * The filters are `status`, `from`, and `to`. `from` and `to` filter `createdAt`. They have the rules of "Time range filters" in `docs/conventions.md`.
   * A `from` that is not before `to` gives 400 `invalid_parameter`.
   * No delivery has a response body of the receiver. The list does not show a delivery after the retention period.
   * An invalid filter gives 400 `invalid_parameter`. A bad page token gives 400 `invalid_page_token`.
   * Error code of `NotFound`: `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_delivery:read"])
  @list
  @get
  list(
    /** ID of the endpoint. */
    @path id: ResourceId,

    ...CursorPageParams,
    ...WebhookDeliveryFilters,
  ): WebhookOk<WebhookDeliveryPage> | WebhookNotFound | WebhookCommonErrors;

  /**
   * Get one delivery with its attempts and the event. A maximum of 100 attempts. No field has the response body of the receiver.
   * The event has its `data`. The permission `events:webhook_delivery:read` gives access to the `data` of the events of the endpoint.
   * A delivery of another endpoint, of a deleted endpoint, or after the retention period gives 404 `webhook_delivery_not_found`.
   * An endpoint that does not exist gives 404 `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_delivery:read"])
  @route("/{deliveryId}")
  @get
  get(
    /** ID of the endpoint. */
    @path id: ResourceId,

    /** ID of the delivery. */
    @path deliveryId: ResourceId,
  ): WebhookOk<WebhookDeliveryDetail> | WebhookNotFound | WebhookCommonErrors;

  /**
   * Replay one delivery. The response is 202 with the delivery. The service sets the delivery to `pending` and starts a new age window.
   * A `pending` or `sending` delivery gives 409 `webhook_delivery_in_progress`. A disabled endpoint gives 409 `webhook_endpoint_disabled`.
   * The `webhook-id` of the replay is the same as for the first attempt. The receiver must delete duplicates by `webhook-id`.
   * The operation writes an audit entry with the action `events:webhook_delivery:replay`. A 403 writes an entry with the result `denied`.
   * Error codes of `NotFound`: `webhook_endpoint_not_found` and `webhook_delivery_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_delivery:replay"])
  @route("/{deliveryId}/replay")
  @post
  replay(
    /** ID of the endpoint. */
    @path id: ResourceId,

    /** ID of the delivery. */
    @path deliveryId: ResourceId,
  ):
    | WebhookAccepted<WebhookDelivery>
    | WebhookNotFound
    | WebhookConflict
    | WebhookCommonErrors;

  /**
   * Replay the deliveries of a time range. `from` and `to` filter `createdAt`. `from` is inclusive and `to` is exclusive.
   * `statuses` has the default `["dead"]`. The values are `dead` and `succeeded`.
   * A `from` that is not before `to` gives 422 `validation_failed` with the pointer `/from`.
   * A disabled endpoint gives 409 `webhook_endpoint_disabled` and changes nothing.
   * The response is 202 with `count`. More than 10000 matched deliveries give 422 `replay_range_too_large` and change nothing.
   * The operation writes an audit entry with the action `events:webhook_delivery:replay`. A 403 writes an entry with the result `denied`.
   * A 422 writes an entry with the result `invalid`.
   * Error code of `NotFound`: `webhook_endpoint_not_found`.
   */
  @extension("x-required-scopes", #["events:webhook_delivery:replay"])
  @route("/replay")
  @post
  replayRange(
    /** ID of the endpoint. */
    @path id: ResourceId,

    @body range: WebhookReplayRange,
  ):
    | WebhookAccepted<WebhookReplayResult>
    | WebhookNotFound
    | WebhookConflict
    | WebhookUnprocessableContent
    | WebhookCommonErrors;
}
