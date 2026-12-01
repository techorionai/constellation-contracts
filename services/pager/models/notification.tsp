using Constellation.Common;

namespace Constellation.Pager;

/** What caused a notification. `test` is a test notification of a channel. */
@friendlyName("NotificationTrigger")
union NotificationTrigger {
  "triggered",
  "acknowledged",
  "resolved",
  "test",
}

/** Status of a notification. */
@friendlyName("NotificationStatus")
union NotificationStatus {
  "pending",
  "sending",
  "sent",
  "failed",
}

/**
 * Why a notification failed. A client must accept a value that it does not know, because a later release can add values.
 * `permanent_rejection`: the receiver refused the notification and a retry cannot help.
 * `attempts_exhausted`: all attempts failed. `channel_gone`: the receiver answered with 410. `channel_deleted`: an admin deleted the channel.
 */
@friendlyName("NotificationFailureCode")
union NotificationFailureCode {
  "permanent_rejection",
  "attempts_exhausted",
  "channel_gone",
  "channel_deleted",
}

/**
 * One send of one alert change to one channel. The notification log has no webhook URL and no email address.
 * `lastErrorKind` is a short code of the last error, for example `timeout` or `tls`. It has no text of the receiver.
 */
@friendlyName("Notification")
model Notification {
  /** ID of the notification. */
  id: ResourceId;

  /** ID of the alert. Not present for a test notification. */
  alertId?: ResourceId;

  /** ID of the channel. */
  channelId: ResourceId;

  /** What caused the notification. */
  trigger: NotificationTrigger;

  /** Status of the notification. */
  status: NotificationStatus;

  /** Number of send attempts. */
  @minValue(0)
  attempts: int32;

  /** Reason of the failure. Only if `status` is `failed`. */
  failureCode?: NotificationFailureCode;

  /** Short code of the last error. */
  @maxLength(64)
  @pattern("^[a-z][a-z0-9_]*$")
  lastErrorKind?: string;

  /** Time when the notification was created. */
  createdAt: utcDateTime;

  /** Time when the notification was changed. */
  updatedAt: utcDateTime;

  /** Time when the send succeeded. Only if `status` is `sent`. */
  sentAt?: utcDateTime;
}

/** One page of notifications. The order is `createdAt` descending, then `id` descending. */
model NotificationPage is CursorPage<Notification>;

/**
 * The JSON body that a `generic` webhook channel sends. The request has the Standard Webhooks headers
 * `webhook-id`, `webhook-timestamp`, and `webhook-signature`, as the events webhooks have (`docs/conventions.md`).
 * For `type` `test`, `alert` is not present. A receiver must not fail on a test.
 */
@friendlyName("PagerWebhookAlertBody")
model PagerWebhookAlertBody {
  /** What caused the notification. */
  type: NotificationTrigger;

  /** The alert. Not present for `test`. */
  alert?: Alert;

  /** Time of the send. */
  sentAt: utcDateTime;
}
