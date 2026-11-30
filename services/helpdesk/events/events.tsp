using Constellation.Common;

namespace Constellation.Helpdesk;

/** The event `helpdesk.ticket.created`. The `subject` is `tickets/<id>`. */
@friendlyName("TicketCreatedEvent")
model TicketCreatedEvent is CloudEvent<TicketCreatedData>;

/** The subject is `tickets/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  TicketCreatedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.ticket.updated`. The `subject` is `tickets/<id>`. */
@friendlyName("TicketUpdatedEvent")
model TicketUpdatedEvent is CloudEvent<TicketUpdatedData>;

/** The subject is `tickets/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  TicketUpdatedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.ticket.status_changed`. The `subject` is `tickets/<id>`. */
@friendlyName("TicketStatusChangedEvent")
model TicketStatusChangedEvent is CloudEvent<TicketStatusChangedData>;

/** The subject is `tickets/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  TicketStatusChangedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.customer.created`. The `subject` is `customers/<id>`. */
@friendlyName("CustomerCreatedEvent")
model CustomerCreatedEvent is CloudEvent<CustomerCreatedData>;

/** The subject is `customers/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  CustomerCreatedEvent.subject,
  "^customers/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.customer.updated`. The `subject` is `customers/<id>`. */
@friendlyName("CustomerUpdatedEvent")
model CustomerUpdatedEvent is CloudEvent<CustomerUpdatedData>;

/** The subject is `customers/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  CustomerUpdatedEvent.subject,
  "^customers/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);
