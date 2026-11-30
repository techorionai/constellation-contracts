using Constellation.Common;

namespace Constellation.Pager;

/**
 * Kind of an alert activity. A client must accept a kind that it does not know,
 * because a later release can add kinds.
 */
@friendlyName("AlertActivityKind")
union AlertActivityKind {
  "triggered",
  "acknowledged",
  "resolved",
}

/**
 * One entry in the history of an alert. A grouped trigger writes no activity.
 * `occurrenceCount` is the `occurrenceCount` of the alert at the time of the activity.
 * Example: a `resolved` activity of an alert with 5 grouped triggers has 5.
 */
@friendlyName("AlertActivity")
model AlertActivity {
  /** ID of the activity. */
  id: ResourceId;

  /** ID of the alert. */
  alertId: ResourceId;

  /** Kind of the activity. */
  kind: AlertActivityKind;

  /** Time of the activity. */
  at: utcDateTime;

  /** The principal that did the activity. Not present for an activity of an origin. */
  actor?: AlertPrincipal;

  /** The `occurrenceCount` of the alert at the time of the activity. */
  @minValue(1)
  occurrenceCount?: int32;
}

/** One page of alert activities. The order is time ascending. */
model AlertActivityPage is CursorPage<AlertActivity>;
