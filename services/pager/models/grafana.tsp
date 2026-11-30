namespace Constellation.Pager;

/**
 * One alert of a Grafana webhook payload. The model is open, because Grafana can add fields.
 * The service reads only `status`, `labels`, `annotations`, `startsAt`, `endsAt`, `fingerprint`, `generatorURL`, `dashboardURL`, `panelURL`, and `silenceURL`.
 * The schema has no length limits on these fields, so a schema decoder does not refuse a batch because of one field.
 * The service maps each alert to the fields of `Alert` with these rules. It truncates or drops a value that is too long or not valid. It never refuses the batch because of one field.
 *
 * - `dedupKey`: the `fingerprint`. If the `fingerprint` is empty, a SHA-256 hash of the sorted labels. The service truncates the value to 255 characters.
 * - `severity`: the label `severity` if it is a known severity. Else the `defaultSeverity` of the alert source.
 * - `summary`: the annotation `summary`, then the label `alertname`. The service removes control characters and truncates the value to 500 characters.
 * - `labels`: the service drops a label with a key that is not valid. It keeps a maximum of 32 entries and truncates each value to 512 characters.
 * - `links`: the service drops a link that is longer than 2048 characters or that has a scheme other than `http` or `https`.
 * - `status`: `firing` is a trigger. `resolved` is a resolve. The service ignores another value.
 */
@friendlyName("GrafanaAlert")
model GrafanaAlert {
  /** Status of the alert: `firing` or `resolved`. */
  status: string;

  /** Labels of the alert. */
  labels?: Record<string>;

  /** Annotations of the alert. */
  annotations?: Record<string>;

  /** Start time, as an RFC 3339 date and time. */
  startsAt?: string;

  /** End time, as an RFC 3339 date and time. Grafana sends `0001-01-01T00:00:00Z` for an alert that did not end. */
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

  /** The alerts of the group. A maximum of 100. The schema has no `maxItems`. The service checks the count at step 8 and gives 422 `too_many_alerts`. */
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
