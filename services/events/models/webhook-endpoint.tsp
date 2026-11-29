import "@typespec/http";
import "@typespec/json-schema";
import "@typespec/openapi";

using OpenAPI;
using Constellation.Common;

namespace Constellation.Events;

/** Why an endpoint is disabled. `admin`: an admin disabled it. `failing`: the service disabled it after failures with no success. `gone`: the receiver gave 410. */
@friendlyName("WebhookDisabledReason")
union WebhookDisabledReason {
  "admin",
  "failing",
  "gone",
}

/**
 * A webhook endpoint. The service sends the selected events to its URL.
 * The `url` can hold a token of the receiver. Each response with this model has the no-store headers.
 * The get and list operations return the `url` to a holder of `events:webhook_endpoint:read`.
 * This model never has the `secret`. A response of get or list with a `secret` is not valid.
 */
@friendlyName("WebhookEndpoint")
@extension("not", #{ properties: #{ secret: #{} }, required: #["secret"] })
model WebhookEndpoint {
  /** ID of the endpoint. */
  id: ResourceId;

  /** URL of the receiver. It has the form `https://` and a host. It can hold a token of the receiver. The service returns it in full to a holder of `events:webhook_endpoint:read`. */
  @minLength(1)
  @maxLength(2048)
  url: string;

  /** Description. It is untrusted text from an admin. A consumer must escape it. */
  @maxLength(256)
  description?: string;

  /** Event types that the service sends to the endpoint. */
  @minItems(1)
  @maxItems(100)
  @TypeSpec.JsonSchema.uniqueItems
  eventTypes: EventType[];

  /**
   * CEL filter over the event. The service limits it to 4096 bytes. An event is sent only if the result is `true`.
   * The limits of the parser, the cost, and the time, and the rule for an evaluation error, are in "CEL filter" of "Outgoing webhooks" in `docs/conventions.md`.
   */
  @minLength(1)
  @maxLength(4096)
  filter?: string;

  /** True if the service sends events to the endpoint. */
  enabled: boolean;

  /** Why the endpoint is disabled. Absent if the endpoint is enabled. */
  disabledReason?: WebhookDisabledReason;

  /** Time at which the endpoint was disabled. Absent if the endpoint is enabled. */
  disabledAt?: utcDateTime;

  /** Time of the first failed delivery of the current failure series. Absent if no failure series is open. */
  failingSince?: utcDateTime;

  /** Time of the last secret rotation. Absent if the secret never rotated. */
  secretRotatedAt?: utcDateTime;

  /** End of the grace time after a rotation. Until this time, the service signs with the old secret too. */
  previousSecretExpiresAt?: utcDateTime;

  /** Version of the endpoint. It increases with each change. */
  revision: int32;

  /** Time of creation. */
  createdAt: utcDateTime;

  /** Time of the last change. */
  updatedAt: utcDateTime;
}

/** The secret of an endpoint. It has the form `whsec_` and the standard base64 of 32 random bytes. */
@friendlyName("WebhookSecret")
@pattern("^whsec_[A-Za-z0-9+/]{43}=$")
scalar WebhookSecret extends string;

/** An endpoint and its signing secret. Only the operations create and rotate give the secret. The service shows it only once. */
@friendlyName("WebhookEndpointWithSecret")
model WebhookEndpointWithSecret {
  ...WebhookEndpoint;

  /** Signing secret. The service does not return it again. */
  secret: WebhookSecret;
}

/** Request to create an endpoint. The endpoint is enabled. */
@friendlyName("WebhookEndpointCreate")
model WebhookEndpointCreate {
  /** URL of the receiver. */
  @minLength(1)
  @maxLength(2048)
  url: string;

  /** Description. */
  @maxLength(256)
  description?: string;

  /** Event types to send. */
  @minItems(1)
  @maxItems(100)
  @TypeSpec.JsonSchema.uniqueItems
  eventTypes: EventType[];

  /** CEL filter. */
  @minLength(1)
  @maxLength(4096)
  filter?: string;
}

/**
 * Request to change an endpoint. A field that is not in the body does not change.
 * `null` for `description` or `filter` deletes the value.
 */
@friendlyName("WebhookEndpointUpdate")
model WebhookEndpointUpdate {
  /** URL of the receiver. */
  @minLength(1)
  @maxLength(2048)
  url?: string;

  /** Description. `null` deletes it. */
  @maxLength(256)
  description?: string | null;

  /** Event types to send. */
  @minItems(1)
  @maxItems(100)
  @TypeSpec.JsonSchema.uniqueItems
  eventTypes?: EventType[];

  /** CEL filter. `null` deletes it. */
  @minLength(1)
  @maxLength(4096)
  filter?: string | null;
}

/** One page of endpoints. */
model WebhookEndpointPage is CursorPage<WebhookEndpoint>;
