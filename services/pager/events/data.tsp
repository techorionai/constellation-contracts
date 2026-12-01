import "@typespec/openapi";
import "@typespec/json-schema";

using TypeSpec.JsonSchema;

namespace Constellation.Pager;

/** A UUID in lowercase text form. The pattern is RE2 syntax. */
@friendlyName("EventResourceId")
@pattern("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
@format("uuid")
scalar EventResourceId extends string;

/** Kind of the origin of an alert in an event. */
@friendlyName("EventOriginKind")
union EventOriginKind {
  "grafana",
  "service",
  "platform_event",
}

/** Severity of an alert in an event. */
@friendlyName("EventAlertSeverity")
union EventAlertSeverity {
  "critical",
  "warning",
  "info",
}

/** Who resolved an alert, in an event. The API model `ResolverKind` in `services/pager/models/alert.tsp` has the same values. Change them together. */
@friendlyName("EventResolvedBy")
union EventResolvedBy {
  "origin",
  "principal",
}

/** Data of the event `pager.alert.triggered`. The service made a new alert. It has no summary and no labels. A reader gets them with `Alerts_get`. */
@jsonSchema
@friendlyName("PagerAlertTriggeredData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PagerAlertTriggeredData {
  /** ID of the alert. */
  alertId: EventResourceId;

  /** Kind of the origin of the alert. */
  originKind: EventOriginKind;

  /** Severity of the alert. */
  severity: EventAlertSeverity;
}

/** Data of the event `pager.alert.acknowledged`. A principal acknowledged the alert. */
@jsonSchema
@friendlyName("PagerAlertAcknowledgedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PagerAlertAcknowledgedData {
  /** ID of the alert. */
  alertId: EventResourceId;
}

/** Data of the event `pager.alert.resolved`. The origin or a principal resolved the alert. */
@jsonSchema
@friendlyName("PagerAlertResolvedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PagerAlertResolvedData {
  /** ID of the alert. */
  alertId: EventResourceId;

  /** Tells if the origin or a principal resolved the alert. */
  resolvedBy: EventResolvedBy;
}

/** Why a notification failed, in an event. The API model `NotificationFailureCode` in `services/pager/models/notification.tsp` has the same values. Change them together. */
@friendlyName("EventNotificationFailureCode")
union EventNotificationFailureCode {
  "permanent_rejection",
  "attempts_exhausted",
  "channel_gone",
  "channel_deleted",
}

/** Why a channel is disabled, in an event. The service writes only `gone`. An admin disable writes no event. */
@friendlyName("EventChannelDisabledReason")
union EventChannelDisabledReason {
  "gone",
}

/** Data of the event `pager.notification.failed`. A notification failed for good. It has no URL and no address. A reader gets the details with the notification log. */
@jsonSchema
@friendlyName("PagerNotificationFailedData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PagerNotificationFailedData {
  /** ID of the notification. */
  notificationId: EventResourceId;

  /** ID of the alert. Not present for a test notification. */
  alertId?: EventResourceId;

  /** ID of the channel. */
  channelId: EventResourceId;

  /** Why the notification failed. */
  failureCode: EventNotificationFailureCode;
}

/** Data of the event `pager.notification_channel.disabled`. The service disabled a channel because the receiver answered with 410. It has no URL and no address. The service also writes an audit entry with the action `pager:notification_channel:disable`, the actor `system`, the ID of the channel, and the reason `gone`. */
@jsonSchema
@friendlyName("PagerNotificationChannelDisabledData")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model PagerNotificationChannelDisabledData {
  /** ID of the channel. */
  channelId: EventResourceId;

  /** Why the channel is disabled. */
  reason: EventChannelDisabledReason;
}
