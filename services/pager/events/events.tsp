using Constellation.Common;

namespace Constellation.Pager;

/** The event `pager.alert.triggered`. The `subject` is `alerts/<id>`. */
@friendlyName("PagerAlertTriggeredEvent")
model PagerAlertTriggeredEvent is CloudEvent<PagerAlertTriggeredData>;

@@pattern(
  PagerAlertTriggeredEvent.subject,
  "^alerts/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `pager.alert.acknowledged`. The `subject` is `alerts/<id>`. */
@friendlyName("PagerAlertAcknowledgedEvent")
model PagerAlertAcknowledgedEvent is CloudEvent<PagerAlertAcknowledgedData>;

@@pattern(
  PagerAlertAcknowledgedEvent.subject,
  "^alerts/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `pager.alert.resolved`. The `subject` is `alerts/<id>`. */
@friendlyName("PagerAlertResolvedEvent")
model PagerAlertResolvedEvent is CloudEvent<PagerAlertResolvedData>;

@@pattern(
  PagerAlertResolvedEvent.subject,
  "^alerts/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `pager.notification.failed`. The `subject` is `notifications/<id>`. */
@friendlyName("PagerNotificationFailedEvent")
model PagerNotificationFailedEvent is CloudEvent<PagerNotificationFailedData>;

@@pattern(
  PagerNotificationFailedEvent.subject,
  "^notifications/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);

/** The event `pager.notification_channel.disabled`. The `subject` is `notification-channels/<id>`. */
@friendlyName("PagerNotificationChannelDisabledEvent")
model PagerNotificationChannelDisabledEvent
  is CloudEvent<PagerNotificationChannelDisabledData>;

@@pattern(
  PagerNotificationChannelDisabledEvent.subject,
  "^notification-channels/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
);
