using Constellation.Common;

namespace Constellation.Pager;

/** Name of an alert source. It is unique. */
@friendlyName("AlertSourceName")
@pattern("^[a-z][a-z0-9-]{0,62}$")
scalar AlertSourceName extends string;

/** Description of an alert source. A maximum of 1024 characters. It has no control character. */
@friendlyName("AlertSourceDescription")
@maxLength(1024)
@pattern("^[^\\x00-\\x1F\\x7F]*$")
scalar AlertSourceDescription extends string;

/**
 * Intake token of an alert source. It is `pgi_` and the base64url form of 32 random bytes with no padding.
 * The service stores only the SHA-256 hash of the token.
 */
@friendlyName("AlertSourceToken")
@pattern("^pgi_[A-Za-z0-9_-]{43}$")
scalar AlertSourceToken extends string;

/** A source that sends alerts to the intake of the pager, for example one Grafana. */
@friendlyName("AlertSource")
model AlertSource {
  /** ID of the alert source. */
  id: ResourceId;

  /** Name of the alert source. */
  name: AlertSourceName;

  /** Kind of the alert source. */
  kind: AlertSourceKind;

  /** Description. */
  description?: AlertSourceDescription;

  /** Severity of an alert when the payload has no severity. The default is `critical`. */
  defaultSeverity: AlertSeverity = "critical";

  /** The last 4 characters of the token. */
  @pattern("^[A-Za-z0-9_-]{4}$")
  tokenHint: string;

  /** Time when the alert source was created. */
  createdAt: utcDateTime;

  /** Time when the alert source was changed. */
  updatedAt: utcDateTime;

  /** Time when the previous token stops to be valid. Present after a token rotation with a grace period of more than 0 seconds. */
  previousTokenExpiresAt?: utcDateTime;
}

/** Request to create an alert source. */
@friendlyName("AlertSourceCreate")
model AlertSourceCreate {
  /** Name of the alert source. */
  name: AlertSourceName;

  /** Kind of the alert source. */
  kind: AlertSourceKind;

  /** Description. */
  description?: AlertSourceDescription;

  /** Severity of an alert when the payload has no severity. The default is `critical`. */
  defaultSeverity?: AlertSeverity;
}

/** Request to change an alert source. A field that is not in the body does not change. */
@friendlyName("AlertSourceUpdate")
model AlertSourceUpdate {
  /** Name of the alert source. */
  name?: AlertSourceName;

  /** Description. */
  description?: AlertSourceDescription;

  /** Severity of an alert when the payload has no severity. */
  defaultSeverity?: AlertSeverity;
}

/** Request to rotate the token of an alert source. */
@friendlyName("AlertSourceRotate")
model AlertSourceRotate {
  /** Time in seconds that the previous token stays valid. Use 0 to stop the previous token at once. */
  @minValue(0)
  @maxValue(86400)
  gracePeriodSeconds?: int32 = 86400;
}

/** An alert source with its token. The token is in the response of the create and the rotate operations only. */
@friendlyName("AlertSourceWithToken")
model AlertSourceWithToken {
  /** The alert source. */
  source: AlertSource;

  /** The token. The service shows it one time. */
  token: AlertSourceToken;
}

/** One page of alert sources. */
model AlertSourcePage is CursorPage<AlertSource>;
