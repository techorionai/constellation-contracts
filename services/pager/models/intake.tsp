namespace Constellation.Pager;

/** Action of an intake request. */
@friendlyName("AlertIntakeAction")
union AlertIntakeAction {
  "trigger",
  "resolve",
}

/** Result of an intake request. */
@friendlyName("AlertIntakeOutcome")
union AlertIntakeOutcome {
  "created",
  "grouped",
  "resolved",
  "ignored",
}

/**
 * The intake request of a service. The service identifies the caller with the `app` claim.
 * A `trigger` needs `severity` and `summary`. A `resolve` needs only `action` and `dedupKey`.
 * The service gives 422 `validation_failed` if a `trigger` has no `severity` or no `summary`.
 */
@friendlyName("AlertIntake")
model AlertIntake {
  /** What the caller wants. */
  action: AlertIntakeAction;

  /** Key that groups the triggers. */
  dedupKey: DedupKey;

  /** Severity. Needed for `trigger`. */
  severity?: AlertSeverity;

  /** Summary. Needed for `trigger`. */
  summary?: AlertSummary;

  /** Details. */
  details?: AlertDetails;

  /** Labels. */
  labels?: AlertLabels;

  /** The resource that the alert is about. */
  resource?: AlertResource;
}

/**
 * Result of an intake request. `created` is a new alert. `grouped` is a trigger that the service added to an open alert.
 * `resolved` is a resolve of an open alert. `ignored` is a resolve with no open alert. `alertId` is not present for `ignored`.
 */
@friendlyName("AlertIntakeResult")
model AlertIntakeResult {
  /** What the service did. */
  outcome: AlertIntakeOutcome;

  /** ID of the alert. */
  alertId?: ResourceId;
}
