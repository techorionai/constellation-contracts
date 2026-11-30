using Constellation.Common;

namespace Constellation.Events;

/** The event `events.webhook_endpoint.created`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointCreatedEvent")
model WebhookEndpointCreatedEvent is CloudEvent<WebhookEndpointCreatedData>;

/** The subject is `webhook-endpoints/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  WebhookEndpointCreatedEvent.subject,
  "^webhook-endpoints/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `events.webhook_endpoint.updated`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointUpdatedEvent")
model WebhookEndpointUpdatedEvent is CloudEvent<WebhookEndpointUpdatedData>;

/** The subject is `webhook-endpoints/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  WebhookEndpointUpdatedEvent.subject,
  "^webhook-endpoints/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `events.webhook_endpoint.deleted`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointDeletedEvent")
model WebhookEndpointDeletedEvent is CloudEvent<WebhookEndpointDeletedData>;

/** The subject is `webhook-endpoints/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  WebhookEndpointDeletedEvent.subject,
  "^webhook-endpoints/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `events.webhook_endpoint.enabled`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointEnabledEvent")
model WebhookEndpointEnabledEvent is CloudEvent<WebhookEndpointEnabledData>;

/** The subject is `webhook-endpoints/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  WebhookEndpointEnabledEvent.subject,
  "^webhook-endpoints/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `events.webhook_endpoint.disabled`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointDisabledEvent")
model WebhookEndpointDisabledEvent is CloudEvent<WebhookEndpointDisabledData>;

/** The subject is `webhook-endpoints/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  WebhookEndpointDisabledEvent.subject,
  "^webhook-endpoints/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `events.webhook_endpoint.secret_rotated`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointSecretRotatedEvent")
model WebhookEndpointSecretRotatedEvent
  is CloudEvent<WebhookEndpointSecretRotatedData>;

/** The subject is `webhook-endpoints/` and the lowercase UUID of the resource. The pattern is RE2 syntax. */
@@pattern(
  WebhookEndpointSecretRotatedEvent.subject,
  "^webhook-endpoints/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);
