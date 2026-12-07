import "@typespec/openapi";
import "@typespec/json-schema";

using TypeSpec.JsonSchema;
using Constellation.Common;

namespace Constellation.Helpdesk;

/**
 * Data of the event `helpdesk.ticket.assigned`. It has IDs only.
 * An assignment with no team and no assignee has no `teamId` and no `assigneeId`.
 */
@jsonSchema
@friendlyName("TicketAssignedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model TicketAssignedData {
  /** ID of the ticket. */
  ticketId: EventResourceId;

  /** Number of the ticket. */
  @minValue(1)
  number: int64;

  /** ID of the team after the change. */
  teamId?: EventResourceId;

  /** ID of the assignee after the change. */
  assigneeId?: EventResourceId;

  /** Type of the assignee after the change. */
  assigneeType?: TeamPrincipalType;

  /** ID of the team before the change. */
  previousTeamId?: EventResourceId;

  /** ID of the assignee before the change. */
  previousAssigneeId?: EventResourceId;
}

/** The event `helpdesk.ticket.assigned`. The `subject` is `tickets/<id>`. */
@friendlyName("TicketAssignedEvent")
model TicketAssignedEvent is CloudEvent<TicketAssignedData>;

@@pattern(
  TicketAssignedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);
