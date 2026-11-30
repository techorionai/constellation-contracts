using Constellation.Common;

namespace Constellation.Identity;

/** The event `identity.api_token.revoked`. The `subject` is `api-tokens/<tokenId>`. */
@friendlyName("ApiTokenRevokedEvent")
model ApiTokenRevokedEvent is CloudEvent<ApiTokenRevokedData>;

@@pattern(
  ApiTokenRevokedEvent.subject,
  "^api-tokens/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);
