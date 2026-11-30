import "@typespec/openapi";
import "@typespec/json-schema";

using TypeSpec.JsonSchema;

namespace Constellation.Events;

/** A UUID in lowercase text form. The pattern is RE2 syntax. */
@friendlyName("EventResourceId")
@pattern("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
@format("uuid")
scalar EventResourceId extends string;

/** Fields of an endpoint that the event `events.webhook_endpoint.updated` can name. */
@friendlyName("WebhookEndpointChangedField")
union WebhookEndpointChangedField {
  "url",
  "description",
  "eventTypes",
  "filter",
}

/** Why an endpoint became disabled. */
@friendlyName("WebhookEndpointDisabledReason")
union WebhookEndpointDisabledReason {
  "admin",
  "failing",
  "gone",
}

/** Data of the event `events.webhook_endpoint.created`. It has no URL and no description. */
@jsonSchema
@friendlyName("WebhookEndpointCreatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model WebhookEndpointCreatedData {
  /** ID of the endpoint. */
  endpointId: EventResourceId;
}

/** Data of the event `events.webhook_endpoint.updated`. It names the changed fields. It does not give their values. */
@jsonSchema
@friendlyName("WebhookEndpointUpdatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model WebhookEndpointUpdatedData {
  /** ID of the endpoint. */
  endpointId: EventResourceId;

  /** Names of the fields that changed. */
  @minItems(1)
  @maxItems(4)
  @JsonSchema.uniqueItems
  changedFields: WebhookEndpointChangedField[];
}

/** Data of the event `events.webhook_endpoint.deleted`. */
@jsonSchema
@friendlyName("WebhookEndpointDeletedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model WebhookEndpointDeletedData {
  /** ID of the endpoint. */
  endpointId: EventResourceId;
}

/** Data of the event `events.webhook_endpoint.enabled`. */
@jsonSchema
@friendlyName("WebhookEndpointEnabledData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model WebhookEndpointEnabledData {
  /** ID of the endpoint. */
  endpointId: EventResourceId;
}

/** Data of the event `events.webhook_endpoint.disabled`. */
@jsonSchema
@friendlyName("WebhookEndpointDisabledData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model WebhookEndpointDisabledData {
  /** ID of the endpoint. */
  endpointId: EventResourceId;

  /** Why the endpoint became disabled. */
  reason: WebhookEndpointDisabledReason;
}

/** Data of the event `events.webhook_endpoint.secret_rotated`. It has no secret. */
@jsonSchema
@friendlyName("WebhookEndpointSecretRotatedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model WebhookEndpointSecretRotatedData {
  /** ID of the endpoint. */
  endpointId: EventResourceId;
}
