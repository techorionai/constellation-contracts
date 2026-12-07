using Http;
using OpenAPI;

namespace Constellation.Helpdesk;

/** Operations on the members of a team. */
@route("/v1/teams/{teamId}/members")
interface TeamMembers {
  /**
   * List all members of a team. The order is `addedAt`. The response has no cursor. A team has a maximum of 200 members.
   * Error code of `NotFound`: `team_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:read"])
  @get
  list(
    /** ID of the team. */
    @path teamId: ResourceId,
  ):
    | TeamMemberListResponse
    | HelpdeskNotFound
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Add a principal to a team. The request is idempotent.
   * A principal that is a member already gives 200 with no change and no audit entry.
   * A principal has the same `principalType` in all teams. A different `principalType` for a principal that is a member of this team or of any other team gives 409 `team_member_type_conflict`.
   * A team with 200 members gives 409 `team_member_limit`.
   * The service writes the audit action `helpdesk:team:add_member`.
   * Error code of `NotFound`: `team_not_found`.
   * Error code of `Conflict`: `team_member_limit` or `team_member_type_conflict`.
   * Error code of `UnprocessableContent`: `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:team:write"])
  @route("/{principalId}")
  @put
  add(
    /** ID of the team. */
    @path teamId: ResourceId,

    /** ID of the principal. */
    @path principalId: ResourceId,

    @body member: TeamMemberAdd,
  ):
    | TeamMemberResponse
    | HelpdeskNotFound
    | HelpdeskConflict
    | HelpdeskUnprocessableContent
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Remove a principal from a team. The response is 204.
   * The open tickets of the member keep their assignee.
   * The service writes the audit action `helpdesk:team:remove_member`.
   * Error code of `NotFound`: `team_not_found` or `team_member_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:team:write"])
  @route("/{principalId}")
  @delete
  remove(
    /** ID of the team. */
    @path teamId: ResourceId,

    /** ID of the principal. */
    @path principalId: ResourceId,
  ):
    | HelpdeskNoContent
    | HelpdeskNotFound
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;
}
