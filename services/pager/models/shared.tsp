import "@typespec/http";

using Http;

namespace Constellation.Pager;

/** A UUID in lowercase text form. The pattern is RE2 syntax. */
@friendlyName("ResourceId")
@pattern("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
@format("uuid")
scalar ResourceId extends string;

/**
 * Key that groups the triggers of one problem. A caller chooses it.
 * The key of an alert is the origin and the `dedupKey`.
 */
@friendlyName("DedupKey")
@minLength(1)
@maxLength(255)
@pattern("^[A-Za-z0-9._:/-]+$")
scalar DedupKey extends string;

/** Short text that tells what the problem is. It has no control character. */
@friendlyName("AlertSummary")
@minLength(1)
@maxLength(500)
@pattern("^[^\\x00-\\x1F\\x7F]+$")
scalar AlertSummary extends string;

/** Long text with details of the problem. */
@friendlyName("AlertDetails")
@maxLength(4096)
scalar AlertDetails extends string;

/**
 * Value of a label. A maximum of 512 characters.
 * A label key has 1 to 128 characters and the pattern `^[A-Za-z_][A-Za-z0-9_.-]*$`.
 * A set of labels has a maximum of 32 entries.
 * The OpenAPI 3.0 schema cannot limit a key or the number of entries, so the service checks them and gives 422 `validation_failed`.
 */
@friendlyName("LabelValue")
@maxLength(512)
scalar LabelValue extends string;

/** Labels of an alert. A map from a label key to a label value. The doc comment of `LabelValue` gives the limits. */
@friendlyName("AlertLabels")
model AlertLabels is Record<LabelValue>;

/** ID of the resource that an alert is about. It has 1 to 128 characters. */
@friendlyName("ResourceRefId")
@minLength(1)
@maxLength(128)
@pattern("^[A-Za-z0-9._:-]+$")
scalar ResourceRefId extends string;

/** Severity of an alert. */
@friendlyName("AlertSeverity")
union AlertSeverity {
  "critical",
  "warning",
  "info",
}

/** Status of an alert. */
@friendlyName("AlertStatus")
union AlertStatus {
  "triggered",
  "acknowledged",
  "resolved",
}

/** Kind of the origin of an alert. */
@friendlyName("OriginKind")
union OriginKind {
  "grafana",
  "service",
  "platform_event",
}

/** Kind of an alert source. Only `grafana` in this release. */
@friendlyName("AlertSourceKind")
union AlertSourceKind {
  "grafana",
}

/**
 * Header values that every pager response has. A cache must not keep the response.
 * An alert has summaries and labels that can have personal data or internal host names.
 */
alias PagerNoStoreHeaders = {
  /** Cache rule. */
  @header("Cache-Control") cacheControl: "no-store";

  /** Cache rule for old HTTP/1.0 caches. */
  @header("Pragma") pragma: "no-cache";
};
