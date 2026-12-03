using Constellation.Common;

namespace Constellation.Helpdesk;

/** The event `helpdesk.ticket.created`. The `subject` is `tickets/<id>`. */
@friendlyName("TicketCreatedEvent")
model TicketCreatedEvent is CloudEvent<TicketCreatedData>;

@@pattern(
  TicketCreatedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.ticket.updated`. The `subject` is `tickets/<id>`. */
@friendlyName("TicketUpdatedEvent")
model TicketUpdatedEvent is CloudEvent<TicketUpdatedData>;

@@pattern(
  TicketUpdatedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.ticket.status_changed`. The `subject` is `tickets/<id>`. */
@friendlyName("TicketStatusChangedEvent")
model TicketStatusChangedEvent is CloudEvent<TicketStatusChangedData>;

@@pattern(
  TicketStatusChangedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.customer.created`. The `subject` is `customers/<id>`. */
@friendlyName("CustomerCreatedEvent")
model CustomerCreatedEvent is CloudEvent<CustomerCreatedData>;

@@pattern(
  CustomerCreatedEvent.subject,
  "^customers/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.customer.updated`. The `subject` is `customers/<id>`. */
@friendlyName("CustomerUpdatedEvent")
model CustomerUpdatedEvent is CloudEvent<CustomerUpdatedData>;

@@pattern(
  CustomerUpdatedEvent.subject,
  "^customers/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.message.received`. The `subject` is `tickets/<id>`. */
@friendlyName("MessageReceivedEvent")
model MessageReceivedEvent is CloudEvent<MessageReceivedData>;

@@pattern(
  MessageReceivedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.reply.created`. The `subject` is `tickets/<id>`. */
@friendlyName("ReplyCreatedEvent")
model ReplyCreatedEvent is CloudEvent<ReplyCreatedData>;

@@pattern(
  ReplyCreatedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.sla.breached`. The `subject` is `tickets/<id>`. */
@friendlyName("SlaBreachedEvent")
model SlaBreachedEvent is CloudEvent<SlaBreachedData>;

@@pattern(
  SlaBreachedEvent.subject,
  "^tickets/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `helpdesk.sla_policy.updated`. The `subject` is `sla-policies/<priority>`. */
@friendlyName("SlaPolicyUpdatedEvent")
model SlaPolicyUpdatedEvent is CloudEvent<SlaPolicyUpdatedData>;

@@pattern(
  SlaPolicyUpdatedEvent.subject,
  "^sla-policies/(low|normal|high|urgent)$"
);
