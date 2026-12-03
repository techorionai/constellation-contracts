using Http;
using OpenAPI;

namespace Constellation.Helpdesk;

/** Operations on the SLA policies. */
@route("/v1/sla-policies")
interface SlaPolicies {
  /**
   * List the 4 SLA policies. The order is `urgent`, `high`, `normal`, `low`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:read"])
  @get
  list():
    | SlaPolicyListResponse
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Replace the SLA policy of one priority. A target that is not in the body has no timer after the change.
   * A change of a policy applies only to new tickets and to later priority changes.
   * An update with no real change returns 200 with the current policy. It writes no event and no audit entry.
   * The service writes the event `helpdesk.sla_policy.updated` and the audit action `helpdesk:sla_policy:update`.
   * Error code of `NotFound`: `sla_policy_not_found` for a priority that is not valid. Error code of `UnprocessableContent`: `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:sla_policy:write"])
  @route("/{priority}")
  @put
  update(
    /** Priority of the policy. */
    @path
    @maxLength(32)
    priority: string,

    @body update: SlaPolicyUpdate,
  ):
    | SlaPolicyResponse
    | HelpdeskNotFound
    | HelpdeskUnprocessableContent
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;
}
