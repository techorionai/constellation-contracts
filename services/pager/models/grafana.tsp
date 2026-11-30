namespace Constellation.Pager;

/**
 * One alert of a Grafana webhook payload. The model is open, because Grafana can add fields.
 * The service reads only `status`, `labels`, `annotations`, `startsAt`, `endsAt`, `fingerprint`, `generatorURL`, `dashboardURL`, `panelURL`, and `silenceURL`.
 */
@friendlyName("GrafanaAlert")
model GrafanaAlert {
  /** Status of the alert: `firing` or `resolved`. */
  status: string;

  /** Labels of the alert. */
  labels?: Record<string>;

  /** Annotations of the alert. */
  annotations?: Record<string>;

  /** Start time. */
  startsAt?: string;

  /** End time. */
  endsAt?: string;

  /** Values of the query. */
  values?: Record<unknown> | null;

  /** URL of the alert rule in Grafana. */
  generatorURL?: string;

  /** Fingerprint of the alert. */
  fingerprint?: string;

  /** URL to silence the alert. */
  silenceURL?: string;

  /** URL of the dashboard. */
  dashboardURL?: string;

  /** URL of the panel. */
  panelURL?: string;

  /** URL of the image. */
  imageURL?: string;

  ...Record<unknown>;
}

/**
 * The webhook payload of a Grafana contact point (payload `version` `"1"`). The model is open, because Grafana can add fields.
 * The service reads only `version` and `alerts`. For each alert, it reads only the fields that `GrafanaAlert` lists.
 */
@friendlyName("GrafanaWebhookPayload")
model GrafanaWebhookPayload {
  /** Version of the payload. The service accepts only `1`. */
  version: string;

  /** Name of the contact point. */
  receiver?: string;

  /** Status of the group: `firing` or `resolved`. */
  status?: string;

  /** ID of the organization. */
  orgId?: int64;

  /** The alerts of the group. A maximum of 100. */
  @maxItems(100)
  alerts: GrafanaAlert[];

  /** Labels that group the alerts. */
  groupLabels?: Record<string>;

  /** Labels that all alerts have. */
  commonLabels?: Record<string>;

  /** Annotations that all alerts have. */
  commonAnnotations?: Record<string>;

  /** External URL of Grafana. */
  externalURL?: string;

  /** Key of the group. */
  groupKey?: string;

  /** Number of alerts that Grafana did not send. */
  truncatedAlerts?: int32;

  /** State of the group. */
  state?: string;

  /** Title of the notification. */
  title?: string;

  /** Message of the notification. */
  message?: string;

  ...Record<unknown>;
}
