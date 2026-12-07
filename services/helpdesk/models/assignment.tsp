import "@typespec/http";

namespace Constellation.Helpdesk;

/**
 * The assignment of a ticket. It is present only when the ticket has a team or an assignee.
 * The service always writes `assigneeType` with `assigneeId`, and never writes one without the other.
 * The service never writes an assignment that has only `assignedAt`. The schema does not enforce these rules.
 */
@friendlyName("TicketAssignment")
model TicketAssignment {
  /** ID of the team of the ticket. */
  teamId?: ResourceId;

  /** ID of the principal that owns the ticket. */
  assigneeId?: ResourceId;

  /** Type of the principal that owns the ticket. */
  assigneeType?: TeamPrincipalType;

  /** Time when the team or the assignee changed last. */
  assignedAt: utcDateTime;
}

/**
 * Request to assign a ticket. The body replaces the full assignment.
 * A field that is not present is cleared. The body `{}` clears the assignment.
 */
@friendlyName("TicketAssignmentUpdate")
model TicketAssignmentUpdate {
  /** ID of the team. */
  teamId?: ResourceId;

  /** ID of the assignee, or `me`. The value `me` is the `sub` of the token. */
  @pattern("^(me|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$")
  assigneeId?: string;
}
