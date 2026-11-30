using Http;
using Constellation.Common;

namespace Constellation.Pager;

/** Kind of an alert link. */
@friendlyName("AlertLinkKind")
union AlertLinkKind {
  "generator",
  "dashboard",
  "panel",
  "silence",
}

/** Who resolved an alert. The event model `EventResolvedBy` in `services/pager/events/data.tsp` has the same values. Change them together. */
@friendlyName("ResolverKind")
union ResolverKind {
  "origin",
  "principal",
}

/** The origin of an alert. The origin and the `dedupKey` are the key of the alert. */
@friendlyName("AlertOrigin")
model AlertOrigin {
  /** Kind of the origin. */
  kind: OriginKind;

  /** ID of the alert source. Only for the kind `grafana`. */
  sourceId?: ResourceId;

  /** Key of the app. For the kind `service`, it is the `app` claim of the caller. For the kind `platform_event`, it is the app of the event. */
  app?: AppKey;
}

/** The resource that an alert is about. A reader builds a link with the link templates of that app. */
@friendlyName("AlertResource")
model AlertResource {
  /** Key of the app that owns the resource. */
  app: AppKey;

  /** Type of the resource. */
  type: ResourceType;

  /** ID of the resource. */
  id: ResourceRefId;
}

/** A link that an alert source gave, for example a dashboard link of Grafana. */
@friendlyName("AlertLink")
model AlertLink {
  /** Kind of the link. */
  kind: AlertLinkKind;

  /**
   * The URL. The scheme must be `http` or `https`. The service drops a link with a different scheme, for example `javascript:` or `data:`, and does not refuse the request.
   */
  @maxLength(2048)
  @pattern("^https?://")
  url: url;
}

/** A principal that did an action on an alert. */
@friendlyName("AlertPrincipal")
model AlertPrincipal {
  /** ID of the principal. */
  @minLength(1)
  @maxLength(128)
  principalId: string;

  /** Type of the principal. */
  principalType: PrincipalType;
}

/** Who resolved an alert. The origin can resolve an alert, for example Grafana after the problem ends. */
@friendlyName("AlertResolver")
model AlertResolver {
  /** `origin` if the origin resolved the alert. `principal` if a person, an agent, or a service resolved it. */
  kind: ResolverKind;

  /** ID of the principal. Only for the kind `principal`. */
  @minLength(1)
  @maxLength(128)
  principalId?: string;

  /** Type of the principal. Only for the kind `principal`. */
  principalType?: PrincipalType;
}

/**
 * One deduplicated problem. While the alert is `triggered` or `acknowledged`, a new trigger with the same origin and `dedupKey`
 * adds 1 to `occurrenceCount` and sets `lastTriggeredAt`. After the alert is `resolved`, a new trigger makes a new alert.
 */
@friendlyName("Alert")
model Alert {
  /** ID of the alert. */
  id: ResourceId;

  /** The origin of the alert. */
  origin: AlertOrigin;

  /** Key that groups the triggers. */
  dedupKey: DedupKey;

  /** Status of the alert. */
  status: AlertStatus;

  /** Severity of the alert. */
  severity: AlertSeverity;

  /** Summary of the problem. */
  summary: AlertSummary;

  /** Details of the problem. */
  details?: AlertDetails;

  /** Labels of the alert. */
  labels: AlertLabels;

  /** Links that the alert source gave. */
  @maxItems(8)
  links: AlertLink[];

  /** The resource that the alert is about. */
  resource?: AlertResource;

  /** Number of triggers that the alert has. */
  @minValue(1)
  occurrenceCount: int32;

  /** Time of the first trigger. */
  firstTriggeredAt: utcDateTime;

  /** Time of the last trigger. */
  lastTriggeredAt: utcDateTime;

  /** Time when the alert was acknowledged. */
  acknowledgedAt?: utcDateTime;

  /** The principal that acknowledged the alert. */
  acknowledgedBy?: AlertPrincipal;

  /** Time when the alert was resolved. */
  resolvedAt?: utcDateTime;

  /** Who resolved the alert. */
  resolvedBy?: AlertResolver;

  /** Time when the alert was created. */
  createdAt: utcDateTime;

  /** Time when the alert was changed. */
  updatedAt: utcDateTime;
}

/**
 * Filter of the list of alerts. `from` and `to` apply to `firstTriggeredAt`.
 * The order of the list is `firstTriggeredAt` descending.
 */
@friendlyName("AlertFilters")
model AlertFilters {
  /** Show only alerts with one of these statuses. */
  @query(#{ explode: true }) status?: AlertStatus[];

  /** Show only alerts with one of these severities. */
  @query(#{ explode: true }) severity?: AlertSeverity[];

  /** Show only alerts with this origin kind. */
  @query originKind?: OriginKind;

  /** Show only alerts of this alert source. */
  @query sourceId?: ResourceId;

  /** Show only alerts of this app. It applies to the origin app. */
  @query app?: AppKey;

  /** Start of the time range, inclusive. */
  @query from?: utcDateTime;

  /** End of the time range, exclusive. */
  @query to?: utcDateTime;
}

/** One page of alerts. */
model AlertPage is CursorPage<Alert>;
