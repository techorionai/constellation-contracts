import "@typespec/http";

using Http;

namespace Constellation.Events;

/** A UUID in lowercase text form. The pattern is RE2 syntax. */
@friendlyName("ResourceId")
@pattern("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
@format("uuid")
scalar ResourceId extends string;

/**
 * Header fields that stop a cache from keeping a response.
 * A cache must not keep the response.
 */
alias WebhookNoStoreHeaders = {
  /** Cache rule. */
  @header("Cache-Control") cacheControl: "no-store";

  /** Cache rule for old HTTP/1.0 caches. */
  @header("Pragma") pragma: "no-cache";
};
