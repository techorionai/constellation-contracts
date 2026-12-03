import "@typespec/openapi";
import "@typespec/json-schema";

using TypeSpec.JsonSchema;

namespace Constellation.Helpdesk;

/** A UUID in lowercase text form. The pattern is RE2 syntax. */
@friendlyName("EventResourceId")
@pattern("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
@format("uuid")
scalar EventResourceId extends string;

/** Fields of a ticket that the event `helpdesk.ticket.updated` can name. */
@friendlyName("TicketChangedField")
union TicketChangedField {
  "subject",
  "description",
  "priority",
}

/** Fields of a customer that the event `helpdesk.customer.updated` can name. */
@friendlyName("CustomerChangedField")
union CustomerChangedField {
  "name",
  "email",
  "phone",
}

/** Data of the event `helpdesk.ticket.created`. It has no free text and no personal data. */
@jsonSchema
@friendlyName("TicketCreatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model TicketCreatedData {
  /** ID of the ticket. */
  ticketId: EventResourceId;

  /** Number of the ticket. */
  @minValue(1)
  number: int64;

  /** Status of the ticket. */
  status: TicketStatus;

  /** Priority of the ticket. */
  priority: TicketPriority;

  /** ID of the customer of the ticket. */
  customerId: EventResourceId;
}

/** Data of the event `helpdesk.ticket.updated`. It names the changed fields. It does not give their values. */
@jsonSchema
@friendlyName("TicketUpdatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model TicketUpdatedData {
  /** ID of the ticket. */
  ticketId: EventResourceId;

  /** Number of the ticket. */
  @minValue(1)
  number: int64;

  /** Names of the fields that changed. */
  @minItems(1)
  @maxItems(3)
  @JsonSchema.uniqueItems
  changedFields: TicketChangedField[];
}

/** Data of the event `helpdesk.ticket.status_changed`. */
@jsonSchema
@friendlyName("TicketStatusChangedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model TicketStatusChangedData {
  /** ID of the ticket. */
  ticketId: EventResourceId;

  /** Number of the ticket. */
  @minValue(1)
  number: int64;

  /** Status before the change. */
  from: TicketStatus;

  /** Status after the change. */
  to: TicketStatus;
}

/** Data of the event `helpdesk.customer.created`. It has no personal data. */
@jsonSchema
@friendlyName("CustomerCreatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model CustomerCreatedData {
  /** ID of the customer. */
  customerId: EventResourceId;
}

/** Data of the event `helpdesk.customer.updated`. It names the changed fields. It does not give their values. */
@jsonSchema
@friendlyName("CustomerUpdatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model CustomerUpdatedData {
  /** ID of the customer. */
  customerId: EventResourceId;

  /** Names of the fields that changed. */
  @minItems(1)
  @maxItems(3)
  @JsonSchema.uniqueItems
  changedFields: CustomerChangedField[];
}

/**
 * Channel of the event `helpdesk.message.received`.
 * The helpdesk sends `web` only after it registers the registration file of the release that adds `web`.
 * A later release can add a value with a new registration file. A consumer must not refuse an event because of an unknown channel.
 */
@friendlyName("MessageReceivedChannel")
union MessageReceivedChannel {
  "email",
  "web",
}

/** Data of the event `helpdesk.message.received`. It has no text, no address, and no subject. */
@jsonSchema
@friendlyName("MessageReceivedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model MessageReceivedData {
  /** ID of the ticket. */
  ticketId: EventResourceId;

  /** Number of the ticket. */
  @minValue(1)
  number: int64;

  /** ID of the message. */
  messageId: EventResourceId;

  /** Channel of the message. */
  channel: MessageReceivedChannel;

  /** True if this message created the ticket. */
  ticketCreated: boolean;
}

/** Data of the event `helpdesk.reply.created`. It has no text and no address. */
@jsonSchema
@friendlyName("ReplyCreatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model ReplyCreatedData {
  /** ID of the ticket. */
  ticketId: EventResourceId;

  /** Number of the ticket. */
  @minValue(1)
  number: int64;

  /** ID of the reply message. */
  messageId: EventResourceId;
}

/** Name of an SLA target. */
@friendlyName("SlaTargetName")
union SlaTargetName {
  "first_response",
  "resolution",
}

/** Fields of an SLA policy that the event `helpdesk.sla_policy.updated` can name. */
@friendlyName("SlaPolicyChangedField")
union SlaPolicyChangedField {
  "first_response_minutes",
  "resolution_minutes",
}

/** Data of the event `helpdesk.sla.breached`. It has no free text. */
@jsonSchema
@friendlyName("SlaBreachedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model SlaBreachedData {
  /** ID of the ticket. */
  ticketId: EventResourceId;

  /** Number of the ticket. */
  @minValue(1)
  number: int64;

  /** The target that breached. */
  target: SlaTargetName;

  /** Priority of the ticket. */
  priority: TicketPriority;

  /** Time when the target was due. */
  dueAt: utcDateTime;
}

/** Data of the event `helpdesk.sla_policy.updated`. It names the changed fields. It does not give their values. */
@jsonSchema
@friendlyName("SlaPolicyUpdatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model SlaPolicyUpdatedData {
  /** Priority of the policy. */
  priority: TicketPriority;

  /** Names of the fields that changed. */
  @minItems(1)
  @maxItems(2)
  @JsonSchema.uniqueItems
  changedFields: SlaPolicyChangedField[];
}
