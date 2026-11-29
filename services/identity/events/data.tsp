import "@typespec/openapi";
import "@typespec/json-schema";

using TypeSpec.JsonSchema;

namespace Constellation.Identity;

/** A UUID in lowercase text form. The pattern is RE2 syntax. */
@friendlyName("EventResourceId")
@pattern("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
@format("uuid")
scalar EventResourceId extends string;

/**
 * The cause of the revoke of an API token. A new value is a MINOR change.
 * It needs a new registration file before the producer sends it.
 * A consumer must not refuse an event because of an unknown value.
 * The consumer must still remove the cached result of the token.
 */
@friendlyName("ApiTokenRevokedReason")
union ApiTokenRevokedReason {
  /** The owner revoked the token. */
  "user",

  /** An admin revoked the token. */
  "admin",

  /** An admin disabled the user. */
  "user_disabled",

  /** The identity service removed a login method of the user. */
  "login_method_removed",

  /** The identity service removed an upstream identity link. */
  "identity_link_removed",
}

/** Data of the event `identity.api_token.revoked`. It has no token value, no hash, no name, and no scope. */
@jsonSchema
@friendlyName("ApiTokenRevokedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model ApiTokenRevokedData {
  /** ID of the API token. It has the same value as the introspection field `jti`. */
  tokenId: EventResourceId;

  /** ID of the owner of the API token. */
  userId: EventResourceId;

  /** The cause of the revoke. */
  reason: ApiTokenRevokedReason;
}
