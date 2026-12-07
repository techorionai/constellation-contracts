using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Helpdesk;

/** Operations on tickets. */
@route("/v1/tickets")
interface Tickets {
  /**
   * List the tickets. The order is `createdAt` descending, then `id` descending.
   * The page token is opaque. A token of another operation or with other filters gives 400 `invalid_page_token`.
   * A filter value that is not valid gives 400 `invalid_parameter`.
   * The filter `assigneeId` has the value `me`, `none`, or a UUID. The value `me` is the `sub` of the token.
   * If the `sub` is not a UUID, `me` gives an empty page. The value `none` gives the tickets that have no assignee.
   * The page token includes the filters `teamId` and `assigneeId`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:read"])
  @list
  @get
  list(...CursorPageParams, ...TicketFilters):
    | TicketPageResponse
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Get one ticket. Error code of `NotFound`: `ticket_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:read"])
  @route("/{ticketId}")
  @get
  get(
    /** ID of the ticket. */
    @path ticketId: ResourceId,
  ):
    | TicketResponse
    | HelpdeskNotFound
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Create a ticket. The status of the new ticket is `open`. The default priority is `normal`. The service sets the number.
   * The token needs `helpdesk:ticket:write` only. The service checks that the customer exists. It does not need `helpdesk:customer:read`.
   * The service writes the event `helpdesk.ticket.created`.
   * Error code of `UnprocessableContent`: `customer_unknown` when the customer does not exist, or `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:write"])
  @post
  create(@body ticket: TicketCreate):
    | TicketCreatedResponse
    | HelpdeskUnprocessableContent
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Change a ticket. A field that is not in the body does not change. The service cannot delete the description.
   * A body with no field gives 400 `empty_update`.
   * An update with no real change returns 200 with the current ticket. It writes no event and no audit entry.
   * A change of the status writes the event `helpdesk.ticket.status_changed`. A change of other fields writes `helpdesk.ticket.updated`.
   * Error code of `NotFound`: `ticket_not_found`. Error code of `UnprocessableContent`: `validation_failed`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:write"])
  @route("/{ticketId}")
  @patch
  update(
    /** ID of the ticket. */
    @path ticketId: ResourceId,

    @body update: TicketUpdate,
  ):
    | TicketResponse
    | HelpdeskNotFound
    | HelpdeskUnprocessableContent
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Assign a ticket to a team and to one member. The body replaces the full assignment.
   * A field that is not in the body is cleared. The body `{}` clears the assignment. The response is the full ticket.
   * The value `me` for `assigneeId` is the `sub` of the token. A `sub` that is not a UUID is never a team member.
   * The checks are in this order. First, the ticket exists, else 404 `ticket_not_found`.
   * Second, the status is not `closed`, else 409 `ticket_closed`. To assign a closed ticket, open it again with `update`.
   * Third, the service resolves `me` and compares the request with the current assignment.
   * If they are the same, the request has no real change. The response is 200 with no change. The service writes no event and no audit entry.
   * Fourth, the team exists, else 422 `team_unknown`.
   * Fifth, the assignee is a member of the team in `teamId`, or of one or more teams if `teamId` is not in the body, else 422 `assignee_not_member`.
   * A principal has the same `principalType` in all teams, so `assigneeType` is the `principalType` of the member in all cases.
   * The service checks the membership only when the request is not the same as the current assignment.
   * An open ticket can keep an assignee that left the team. A repeat of the same body then gives 200 with no change.
   * To clear such an assignee, send `{}`. To change it, send a body with a different team or assignee.
   * The operation does not change `updatedAt` and does not write `helpdesk.ticket.updated`.
   * A change of the team or the assignee changes `assignedAt`, writes the event `helpdesk.ticket.assigned`,
   * and writes the audit action `helpdesk:ticket:assign`. A change of the status keeps the assignment.
   * Error code of `NotFound`: `ticket_not_found`. Error code of `Conflict`: `ticket_closed`.
   * Error code of `UnprocessableContent`: `validation_failed`, `team_unknown`, or `assignee_not_member`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:write"])
  @route("/{ticketId}/assignment")
  @put
  assign(
    /** ID of the ticket. */
    @path ticketId: ResourceId,

    @body assignment: TicketAssignmentUpdate,
  ):
    | TicketResponse
    | HelpdeskNotFound
    | HelpdeskConflict
    | HelpdeskUnprocessableContent
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;
}
