using Constellation.Common;

namespace Constellation.Identity;

/** The event `identity.api_token.revoked`. The `subject` is `api-tokens/<tokenId>`. */
@friendlyName("ApiTokenRevokedEvent")
model ApiTokenRevokedEvent is CloudEvent<ApiTokenRevokedData>;
