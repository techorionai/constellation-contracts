using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Pager;

/** Operations on alerts. */
@route("/v1/alerts")
interface Alerts {
  /**
   * Send a trigger or a resolve for one problem. This is the intake for services.
   * The key of an alert is the origin and the `dedupKey`. The origin of this operation has the kind `service` and the `app` claim of the caller.
   * The work is synchronous. The response is 201 for the outcome `created` and 200 for the other outcomes.
   * A `trigger` with no open alert (`triggered` or `acknowledged`) makes a new alert. The outcome is `created`.
   * A `trigger` with an open alert adds 1 to `occurrenceCount` and sets `lastTriggeredAt`. The outcome is `grouped`. A grouped trigger writes no event and no activity.
   * A `resolve` with an open alert resolves it. The outcome is `resolved`. A `resolve` with no open alert gives the outcome `ignored` and no `alertId`.
   * After an alert is `resolved`, a new trigger with the same key makes a new alert.
   * A repeated trigger gives `grouped` and a repeated resolve gives `ignored`. Thus a retry is safe, and the operation has no `Idempotency-Key` header.
   * Limits: `dedupKey` 1 to 255 characters. `summary` 1 to 500 characters. `details` 0 to 4096 characters. `labels` a maximum of 32 entries. The service checks the label keys and the count of entries and gives 422 `validation_failed`.
   * A `trigger` with no `severity` or no `summary` gives 422 `validation_failed`.
   * A caller with no `app` claim gives 422 `app_claim_required`.
   * The body has a maximum of 64 KiB. A larger body gives 413 `content_too_large`.
   * The operation writes an audit entry with the action `pager:alert:trigger` for a trigger and `pager:alert:resolve` for a resolve, the ID of the alert, and the result.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:alert:create"])
  @post
  create(@body intake: AlertIntake):
    | PagerCreated<AlertIntakeResult>
    | PagerOk<AlertIntakeResult>
    | PagerContentTooLarge
    | PagerUnprocessableContent
    | PagerCommonErrors;

  /**
   * List the alerts. The order is `firstTriggeredAt` descending, then `id` descending.
   * `from` is inclusive and `to` is exclusive. Both apply to `firstTriggeredAt`.
   * The page token is opaque. A token of another operation or with other filters gives 400 `invalid_page_token`.
   * A filter value that is not valid gives 400 `invalid_parameter`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:alert:read"])
  @list
  @get
  list(...CursorPageParams, ...AlertFilters):
    | PagerOk<AlertPage>
    | PagerCommonErrors;

  /**
   * Get one alert. Error code of `NotFound`: `alert_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:alert:read"])
  @route("/{id}")
  @get
  get(
    /** ID of the alert. */
    @path id: ResourceId,
  ): PagerOk<Alert> | PagerNotFound | PagerCommonErrors;

  /**
   * Acknowledge an alert. The status changes from `triggered` to `acknowledged`.
   * An alert that is `acknowledged` gives 200 and no change. An alert that is `resolved` gives 409 `alert_resolved`.
   * The operation writes an audit entry with the action `pager:alert:acknowledge`, the ID of the alert, and the result.
   * Error code of `NotFound`: `alert_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:alert:manage"])
  @route("/{id}/acknowledge")
  @post
  acknowledge(
    /** ID of the alert. */
    @path id: ResourceId,
  ): PagerOk<Alert> | PagerNotFound | PagerConflict | PagerCommonErrors;

  /**
   * Resolve an alert. The status changes from `triggered` or `acknowledged` to `resolved`.
   * An alert that is `resolved` gives 200 and no change. `resolvedBy` tells if the origin or a principal resolved the alert.
   * A new trigger with the same key after the resolve makes a new alert.
   * The operation writes an audit entry with the action `pager:alert:resolve`, the ID of the alert, and the result.
   * Error code of `NotFound`: `alert_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:alert:manage"])
  @route("/{id}/resolve")
  @post
  resolve(
    /** ID of the alert. */
    @path id: ResourceId,
  ): PagerOk<Alert> | PagerNotFound | PagerCommonErrors;
}
