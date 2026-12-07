using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Helpdesk;

/** Operations on teams. */
@route("/v1/teams")
interface Teams {
  /**
   * List the teams. The order is `name` in lowercase, compared by Unicode code point, then `id`.
   * The page token is opaque. A token of another operation gives 400 `invalid_page_token`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:read"])
  @list
  @get
  list(...CursorPageParams):
    | TeamPageResponse
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Get one team. Error code of `NotFound`: `team_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:read"])
  @route("/{teamId}")
  @get
  get(
    /** ID of the team. */
    @path teamId: ResourceId,
  ):
    | TeamResponse
    | HelpdeskNotFound
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Create a team. The name is unique. The service ignores case when it compares names.
   * The service writes the audit action `helpdesk:team:create`.
   * Error code of `Conflict`: `team_name_taken`. Error code of `UnprocessableContent`: `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:team:write"])
  @post
  create(@body team: TeamCreate):
    | TeamCreatedResponse
    | HelpdeskConflict
    | HelpdeskUnprocessableContent
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Change a team. A field that is not in the body does not change.
   * A client cannot clear the description. To change it, send a new description of 1 to 500 characters.
   * A body with no field gives 400 `empty_update`.
   * An update with no real change returns 200 with the current team. It writes no event and no audit entry.
   * The service writes the audit action `helpdesk:team:update`.
   * Error code of `NotFound`: `team_not_found`. Error code of `Conflict`: `team_name_taken`.
   * Error code of `UnprocessableContent`: `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:team:write"])
  @route("/{teamId}")
  @patch
  update(
    /** ID of the team. */
    @path teamId: ResourceId,

    @body update: TeamUpdate,
  ):
    | TeamResponse
    | HelpdeskNotFound
    | HelpdeskConflict
    | HelpdeskUnprocessableContent
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Delete a team. The response is 204.
   * A team that is in the assignment of a ticket with a status other than `closed` gives 409 `team_in_use`.
   * When the team is deleted, the assignment of each closed ticket of the team loses the team and the assignee.
   * The service writes no event for these closed tickets. It does not change `assignedAt` or `updatedAt`, and it writes no audit entry for each ticket.
   * The service writes the audit action `helpdesk:team:delete`.
   * Error code of `NotFound`: `team_not_found`. Error code of `Conflict`: `team_in_use`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:team:write"])
  @route("/{teamId}")
  @delete
  delete(
    /** ID of the team. */
    @path teamId: ResourceId,
  ):
    | HelpdeskNoContent
    | HelpdeskNotFound
    | HelpdeskConflict
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;
}
