using Constellation.Common;

namespace Constellation.Pager;

/** Kind of an alert activity. */
@friendlyName("AlertActivityKind")
union AlertActivityKind {
  "triggered",
  "acknowledged",
  "resolved",
  "notification_sent",
  "notification_failed",
}

/**
 * One entry in the history of an alert. A grouped trigger writes no activity.
 * `occurrenceCount` is the `occurrenceCount` of the alert at the time of the activity.
 * Example: a `resolved` activity of an alert with 5 grouped triggers has 5.
 * The kinds `notification_sent` and `notification_failed` have no `actor`, because the service sends the notification with no principal.
 * They have `notificationId` and `channelId`. The other kinds have neither.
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

  /** ID of the notification. Only for the kinds `notification_sent` and `notification_failed`. */
  notificationId?: ResourceId;

  /** ID of the channel. Only for the kinds `notification_sent` and `notification_failed`. */
  channelId?: ResourceId;
}

/** One page of alert activities. The order is time ascending. */
model AlertActivityPage is CursorPage<AlertActivity>;
