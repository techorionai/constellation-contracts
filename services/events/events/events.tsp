using Constellation.Common;

namespace Constellation.Events;

/** The event `events.webhook_endpoint.created`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointCreatedEvent")
model WebhookEndpointCreatedEvent is CloudEvent<WebhookEndpointCreatedData>;

/** The event `events.webhook_endpoint.updated`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointUpdatedEvent")
model WebhookEndpointUpdatedEvent is CloudEvent<WebhookEndpointUpdatedData>;

/** The event `events.webhook_endpoint.deleted`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointDeletedEvent")
model WebhookEndpointDeletedEvent is CloudEvent<WebhookEndpointDeletedData>;

/** The event `events.webhook_endpoint.enabled`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointEnabledEvent")
model WebhookEndpointEnabledEvent is CloudEvent<WebhookEndpointEnabledData>;

/** The event `events.webhook_endpoint.disabled`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointDisabledEvent")
model WebhookEndpointDisabledEvent is CloudEvent<WebhookEndpointDisabledData>;

/** The event `events.webhook_endpoint.secret_rotated`. The `subject` is `webhook-endpoints/<id>`. */
@friendlyName("WebhookEndpointSecretRotatedEvent")
model WebhookEndpointSecretRotatedEvent
  is CloudEvent<WebhookEndpointSecretRotatedData>;
