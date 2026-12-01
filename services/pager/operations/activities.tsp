using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Pager;

/** Operations on the activities of an alert. */
@route("/v1/alerts/{id}/activities")
interface AlertActivities {
  /**
   * List the activities of an alert. The order is time ascending, then `id` ascending.
   * The kinds are `triggered`, `acknowledged`, `resolved`, `notification_sent`, and `notification_failed`. A client must accept a kind that it does not know, because a later release can add kinds.
   * The page token is opaque. A token of another operation or with other filters gives 400 `invalid_page_token`.
   * Error code of `NotFound`: `alert_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:alert:read"])
  @list
  @get
  list(
    /** ID of the alert. */
    @path id: ResourceId,

    ...CursorPageParams,
  ): PagerOk<AlertActivityPage> | PagerNotFound | PagerCommonErrors;
}
