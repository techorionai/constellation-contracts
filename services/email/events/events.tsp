using Constellation.Common;

namespace Constellation.Email;

/** The event `email.message.sent`. The `subject` is `messages/<id>`. */
@friendlyName("EmailMessageSentEvent")
model EmailMessageSentEvent is CloudEvent<EmailMessageSentData>;

/** The subject is `messages/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  EmailMessageSentEvent.subject,
  "^messages/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `email.message.failed`. The `subject` is `messages/<id>`. */
@friendlyName("EmailMessageFailedEvent")
model EmailMessageFailedEvent is CloudEvent<EmailMessageFailedData>;

/** The subject is `messages/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  EmailMessageFailedEvent.subject,
  "^messages/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `email.message.suppressed`. The `subject` is `messages/<id>`. */
@friendlyName("EmailMessageSuppressedEvent")
model EmailMessageSuppressedEvent is CloudEvent<EmailMessageSuppressedData>;

/** The subject is `messages/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  EmailMessageSuppressedEvent.subject,
  "^messages/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `email.message.delivered`. The `subject` is `messages/<id>`. */
@friendlyName("EmailMessageDeliveredEvent")
model EmailMessageDeliveredEvent is CloudEvent<EmailMessageDeliveredData>;

/** The subject is `messages/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  EmailMessageDeliveredEvent.subject,
  "^messages/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `email.message.bounced`. The `subject` is `messages/<id>`. */
@friendlyName("EmailMessageBouncedEvent")
model EmailMessageBouncedEvent is CloudEvent<EmailMessageBouncedData>;

/** The subject is `messages/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  EmailMessageBouncedEvent.subject,
  "^messages/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `email.message.complained`. The `subject` is `messages/<id>`. */
@friendlyName("EmailMessageComplainedEvent")
model EmailMessageComplainedEvent is CloudEvent<EmailMessageComplainedData>;

/** The subject is `messages/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  EmailMessageComplainedEvent.subject,
  "^messages/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `email.inbound.received`. The `subject` is `inbound-messages/<id>`. The service publishes it only for a stored and parsed message with no virus verdict `fail`. */
@friendlyName("EmailInboundReceivedEvent")
model EmailInboundReceivedEvent is CloudEvent<EmailInboundReceivedData>;

/** The subject is `inbound-messages/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  EmailInboundReceivedEvent.subject,
  "^inbound-messages/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);
