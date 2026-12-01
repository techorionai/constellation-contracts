import "@typespec/openapi";

using OpenAPI;
using Constellation.Common;

namespace Constellation.Pager;

/** Name of a notification channel. It is unique. */
@friendlyName("NotificationChannelName")
@pattern("^[a-z][a-z0-9-]{0,62}$")
scalar NotificationChannelName extends string;

/**
 * An email address of a channel. The contract checks the length and that the address has no control character and no space.
 * The service checks the form of the address. The addresses are personal data, so they are only in channel responses.
 */
@friendlyName("ChannelAddress")
@minLength(3)
@maxLength(254)
@pattern("^[^\\x00-\\x20\\x7F]+$")
scalar ChannelAddress extends string;

/** Kind of a notification channel. */
@friendlyName("ChannelKind")
union ChannelKind {
  "email",
  "webhook",
}

/** Format of the body of a webhook channel. */
@friendlyName("WebhookFormat")
union WebhookFormat {
  "slack",
  "teams",
  "discord",
  "generic",
}

/** Why a channel is disabled. `admin`: an admin set `enabled` to `false`. `gone`: the receiver answered with 410. The automatic disable writes an audit entry with the action `pager:notification_channel:disable`, the actor `system`, the ID of the channel, and the reason `gone`. */
@friendlyName("ChannelDisabledReason")
union ChannelDisabledReason {
  "admin",
  "gone",
}

/** An alert change that a channel can send. */
@friendlyName("ChannelNotifyOn")
union ChannelNotifyOn {
  "triggered",
  "acknowledged",
  "resolved",
}

/**
 * Receiver URL of a webhook channel. A maximum of 2048 characters. The schema has no scheme pattern.
 * The URL is a secret, because the URL of Slack, Teams, and Discord has a token in its path. It is write-only: only create and update requests have it. No response has it.
 * The rules are the rules of `docs/conventions.md`, section "Outgoing webhooks". The scheme is `https`, or `http` only when the operator allows it.
 * The URL has no user info and no fragment. The address rules apply. A violation of the form gives 422 `invalid_webhook_url`. A refused address gives 422 `webhook_url_refused`.
 */
@friendlyName("ChannelWebhookUrl")
@minLength(1)
@maxLength(2048)
scalar ChannelWebhookUrl extends string;

/**
 * A place where the pager sends the changes of an alert. Each enabled channel gets each alert change that passes `minSeverity` and `notifyOn`.
 * The response has no webhook URL. It has only `urlHost`. It has no signing secret.
 * Each channel response has the no-store headers, because the addresses are personal data.
 */
@friendlyName("NotificationChannel")
model NotificationChannel {
  /** ID of the channel. */
  id: ResourceId;

  /** Name of the channel. */
  name: NotificationChannelName;

  /** Kind of the channel. */
  kind: ChannelKind;

  /** `false` if the channel does not get notifications. */
  enabled: boolean;

  /** Reason, if `enabled` is `false`. */
  disabledReason?: ChannelDisabledReason;

  /** The channel gets only alerts with this severity or a higher severity. The default is `warning`. */
  minSeverity: AlertSeverity = "warning";

  /** The alert changes that the channel gets. A set with no duplicate. The default is all 3. */
  @minItems(1)
  @maxItems(3)
  @TypeSpec.OpenAPI.extension("uniqueItems", true)
  notifyOn: ChannelNotifyOn[];

  /** Email addresses. Only for the kind `email`. */
  @minItems(1)
  @maxItems(20)
  addresses?: ChannelAddress[];

  /** Format of the body. Only for the kind `webhook`. */
  format?: WebhookFormat;

  /** Host and port of the receiver URL. Only for the kind `webhook`. It has no scheme, no path, and no query. */
  @maxLength(260)
  urlHost?: string;

  /** Time when the channel was created. */
  createdAt: utcDateTime;

  /** Time when the channel was changed. */
  updatedAt: utcDateTime;
}

/** Fields that all create requests have. */
alias ChannelCreateCommon = {
  /** Name of the channel. */
  name: NotificationChannelName;

  /** `false` to make the channel disabled. The default is `true`. */
  enabled?: boolean = true;

  /** The channel gets only alerts with this severity or a higher severity. The default is `warning`. */
  minSeverity?: AlertSeverity;

  /** The alert changes that the channel gets. A set with no duplicate. The default is all 3. */
  @minItems(1)
  @maxItems(3)
  @TypeSpec.OpenAPI.extension("uniqueItems", true)
  notifyOn?: ChannelNotifyOn[];
};

/** Request to create an email channel. The sender address is a setting of the pager service. */
@friendlyName("EmailChannelCreate")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model EmailChannelCreate {
  ...ChannelCreateCommon;

  /** Kind of the channel. */
  kind: "email";

  /** Email addresses. 1 to 20 addresses. */
  @minItems(1)
  @maxItems(20)
  addresses: ChannelAddress[];
}

/** Request to create a webhook channel. */
@friendlyName("WebhookChannelCreate")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model WebhookChannelCreate {
  ...ChannelCreateCommon;

  /** Kind of the channel. */
  kind: "webhook";

  /** Format of the body. */
  format: WebhookFormat;

  /** Receiver URL. It is write-only. */
  url: ChannelWebhookUrl;
}

/** Request to create a channel. The body is an email channel or a webhook channel. A body with fields of both kinds is not valid. */
@oneOf
@friendlyName("NotificationChannelCreate")
union NotificationChannelCreate {
  email: EmailChannelCreate,
  webhook: WebhookChannelCreate,
}

/**
 * Request to change a channel. A field that is not in the body does not change. A body with no field gives 400 `empty_update`.
 * `kind` and `format` cannot change. To change them, an admin deletes the channel and creates a new one.
 * A field of the other kind (`addresses` for a webhook channel, `url` for an email channel) gives 422 `validation_failed`.
 * `enabled` `false` sets `disabledReason` to `admin`. `enabled` `true` clears `disabledReason`, also the value `gone`.
 */
@friendlyName("NotificationChannelUpdate")
@TypeSpec.OpenAPI.extension("additionalProperties", false)
model NotificationChannelUpdate {
  /** Name of the channel. */
  name?: NotificationChannelName;

  /** `false` to disable the channel. `true` to enable it. */
  enabled?: boolean;

  /** The channel gets only alerts with this severity or a higher severity. */
  minSeverity?: AlertSeverity;

  /** The alert changes that the channel gets. A set with no duplicate. */
  @minItems(1)
  @maxItems(3)
  @TypeSpec.OpenAPI.extension("uniqueItems", true)
  notifyOn?: ChannelNotifyOn[];

  /** Email addresses. Only for an email channel. */
  @minItems(1)
  @maxItems(20)
  addresses?: ChannelAddress[];

  /** Receiver URL. Only for a webhook channel. It is write-only. */
  url?: ChannelWebhookUrl;
}

/**
 * Signing secret of a `generic` webhook channel. It is `whsec_` and the standard base64 of 32 random bytes.
 * The rules are the rules of the events webhooks in `docs/conventions.md`.
 */
@friendlyName("ChannelSigningSecret")
@pattern("^whsec_[A-Za-z0-9+/]{43}=$")
scalar ChannelSigningSecret extends string;

/**
 * A channel with its signing secret. The secret is in the response of the create and the rotate operations only.
 * Only a `generic` webhook channel has a secret. `slack`, `teams`, `discord`, and email channels have none.
 * The service shows the secret one time. After a rotation, the previous secret also signs for 24 hours.
 */
@friendlyName("NotificationChannelWithSecret")
model NotificationChannelWithSecret {
  /** The channel. */
  channel: NotificationChannel;

  /** The signing secret. It is not present for a channel with no signing secret. */
  signingSecret?: ChannelSigningSecret;
}

/** One page of notification channels. The order is `createdAt` descending, then `id` descending. */
model NotificationChannelPage is CursorPage<NotificationChannel>;
