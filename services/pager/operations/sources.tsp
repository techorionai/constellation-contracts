using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Pager;

/** Operations on alert sources. */
@route("/v1/alert-sources")
interface AlertSources {
  /**
   * List the alert sources. The order is `createdAt` descending, then `id` descending.
   * The response has no token. The page token is opaque. A token of another operation gives 400 `invalid_page_token`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:source:read"])
  @list
  @get
  list(...CursorPageParams): PagerOk<AlertSourcePage> | PagerCommonErrors;

  /**
   * Get one alert source. The response has `tokenHint` and no token. Error code of `NotFound`: `alert_source_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:source:read"])
  @route("/{id}")
  @get
  get(
    /** ID of the alert source. */
    @path id: ResourceId,
  ): PagerOk<AlertSource> | PagerNotFound | PagerCommonErrors;

  /**
   * Create an alert source. The response has the token one time. The service stores only the SHA-256 hash of the token.
   * The token is `pgi_` and the base64url form of 32 random bytes with no padding.
   * The operation writes an audit entry with the action `pager:alert_source:create`, the ID of the alert source, and the result. The entry has no token. The token, its hash, and the `Authorization` header value are not in logs, spans, metrics, or error bodies.
   * Error code of `Conflict`: `alert_source_name_taken`. Error code of `UnprocessableContent`: `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:source:write"])
  @post
  create(@body source: AlertSourceCreate):
    | PagerCreated<AlertSourceWithToken>
    | PagerConflict
    | PagerUnprocessableContent
    | PagerCommonErrors;

  /**
   * Change an alert source. A field that is not in the body does not change. A body with no field gives 400 `empty_update`.
   * The operation writes an audit entry with the action `pager:alert_source:update`, the ID of the alert source, the names of the changed fields, and the result.
   * Error code of `NotFound`: `alert_source_not_found`. Error code of `Conflict`: `alert_source_name_taken`. Error code of `UnprocessableContent`: `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:source:write"])
  @route("/{id}")
  @patch
  update(
    /** ID of the alert source. */
    @path id: ResourceId,

    @body update: AlertSourceUpdate,
  ):
    | PagerOk<AlertSource>
    | PagerNotFound
    | PagerConflict
    | PagerUnprocessableContent
    | PagerCommonErrors;

  /**
   * Delete an alert source. The token of the source stops to be valid. The alerts of the source stay.
   * The operation writes an audit entry with the action `pager:alert_source:delete`, the ID of the alert source, and the result.
   * Error code of `NotFound`: `alert_source_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:source:write"])
  @route("/{id}")
  @delete
  delete(
    /** ID of the alert source. */
    @path id: ResourceId,
  ): PagerNoContent | PagerNotFound | PagerCommonErrors;

  /**
   * Make a new token for an alert source. The response has the new token one time.
   * The body is optional. `gracePeriodSeconds` is the time that the previous token stays valid. It is 0 to 86400 seconds. The default is 86400 (24 hours). With 0, the previous token stops to be valid at once. Use 0 if the previous token leaked.
   * `previousTokenExpiresAt` of the source gives the end time. It is not present if the grace period is 0.
   * The operation writes an audit entry with the action `pager:alert_source:rotate_token`, the ID of the alert source, the value of `gracePeriodSeconds`, and the result. The entry has no token. The token, its hash, and the `Authorization` header value are not in logs, spans, metrics, or error bodies.
   * Error code of `UnprocessableContent`: `validation_failed`.
   * Error code of `NotFound`: `alert_source_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:source:write"])
  @route("/{id}/rotate-token")
  @post
  rotateToken(
    /** ID of the alert source. */
    @path id: ResourceId,

    @body rotate?: AlertSourceRotate,
  ):
    | PagerOk<AlertSourceWithToken>
    | PagerNotFound
    | PagerUnprocessableContent
    | PagerCommonErrors;
}
