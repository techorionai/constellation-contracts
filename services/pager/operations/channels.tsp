using Http;
using OpenAPI;
using Constellation.Common;

namespace Constellation.Pager;

/**
 * Operations on notification channels.
 * Each operation needs a token with the single audience `pager`. An array of audiences, even `["pager"]`, gives 401.
 * Each operation that writes (create, update, delete, test, and rotate the secret) writes an audit entry. A 403 writes an entry with the result `denied`. A 422 writes an entry with the result `invalid`.
 * No log record, span attribute, metric label, or error body of any operation, or of the background send, has a webhook URL, an address, or a secret. This includes the attributes `url.full` and `http.url`, and the URL in an error message of the HTTP client.
 */
@route("/v1/notification-channels")
interface NotificationChannels {
  /**
   * List the notification channels. The order is `createdAt` descending, then `id` descending.
   * The response has the addresses of email channels and `urlHost` of webhook channels. It has no webhook URL and no signing secret.
   * The page token is opaque. A token of another operation gives 400 `invalid_page_token`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:read"])
  @list
  @get
  list(...CursorPageParams):
    | PagerOk<NotificationChannelPage>
    | PagerCommonErrors;

  /**
   * Get one notification channel. The response has no webhook URL and no signing secret. Error code of `NotFound`: `notification_channel_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:read"])
  @route("/{id}")
  @get
  get(
    /** ID of the notification channel. */
    @path id: ResourceId,
  ): PagerOk<NotificationChannel> | PagerNotFound | PagerCommonErrors;

  /**
   * Create a notification channel. A `generic` webhook channel gets a signing secret. The response has it one time.
   * The channels `slack`, `teams`, `discord`, and email have no signing secret. The service stores the webhook URL in its secrets store.
   * The webhook URL follows the rules of `docs/conventions.md`, section "Outgoing webhooks". A violation of the form gives 422 `invalid_webhook_url`. A refused address gives 422 `webhook_url_refused`.
   * The operation writes an audit entry with the action `pager:notification_channel:create`, the ID of the channel, and the result. The entry has no webhook URL, no address, and no secret.
   * The rules of the interface about the log, the single audience, and the audit results `denied` and `invalid` apply.
   * Error code of `Conflict`: `notification_channel_name_taken`. Error code of `UnprocessableContent`: `validation_failed`, `invalid_webhook_url`, or `webhook_url_refused`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:write"])
  @post
  create(@body channel: NotificationChannelCreate):
    | PagerCreated<NotificationChannelWithSecret>
    | PagerConflict
    | PagerUnprocessableContent
    | PagerCommonErrors;

  /**
   * Change a notification channel. A field that is not in the body does not change. A body with no field gives 400 `empty_update`.
   * `kind` and `format` cannot change. A field of the other kind gives 422 `validation_failed`.
   * `enabled` `false` sets `disabledReason` to `admin`. `enabled` `true` clears `disabledReason`, also the value `gone`.
   * When a receiver answers 410, the service disables the channel with `disabledReason` `gone`. It writes an audit entry with the action `pager:notification_channel:disable`, the actor `system`, the ID of the channel, and the reason `gone`.
   * The operation writes an audit entry with the action `pager:notification_channel:update`, the ID of the channel, the names of the changed fields, and the result. The entry has no webhook URL, no address, and no secret.
   * Error code of `NotFound`: `notification_channel_not_found`. Error code of `Conflict`: `notification_channel_name_taken`. Error code of `UnprocessableContent`: `validation_failed`, `invalid_webhook_url`, or `webhook_url_refused`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:write"])
  @route("/{id}")
  @patch
  update(
    /** ID of the notification channel. */
    @path id: ResourceId,

    @body update: NotificationChannelUpdate,
  ):
    | PagerOk<NotificationChannel>
    | PagerNotFound
    | PagerConflict
    | PagerUnprocessableContent
    | PagerCommonErrors;

  /**
   * Delete a notification channel. A notification that is not sent gets the status `failed` with the failure code `channel_deleted`.
   * The operation writes an audit entry with the action `pager:notification_channel:delete`, the ID of the channel, and the result.
   * Error code of `NotFound`: `notification_channel_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:write"])
  @route("/{id}")
  @delete
  delete(
    /** ID of the notification channel. */
    @path id: ResourceId,
  ): PagerNoContent | PagerNotFound | PagerCommonErrors;

  /**
   * Queue one test notification for a channel. The response has the notification with the trigger `test` and no `alertId`. The send is in the background.
   * The result is in the notification log of the channel. The `generic` body of a test has the type `test` and no `alert`.
   * The operation writes an audit entry with the action `pager:notification_channel:test`, the ID of the channel, and the result.
   * Error code of `NotFound`: `notification_channel_not_found`. Error code of `Conflict`: `notification_channel_disabled`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:write"])
  @route("/{id}/test")
  @post
  test(
    /** ID of the notification channel. */
    @path id: ResourceId,
  ):
    | PagerAccepted<Notification>
    | PagerNotFound
    | PagerConflict
    | PagerCommonErrors;

  /**
   * Make a new signing secret for a `generic` webhook channel. The response has the new secret one time.
   * The previous secret also signs for 24 hours.
   * The operation writes an audit entry with the action `pager:notification_channel:rotate_secret`, the ID of the channel, and the result. The entry has no secret.
   * Error code of `NotFound`: `notification_channel_not_found`. Error code of `Conflict`: `no_signing_secret`. The channel is not a `generic` webhook channel.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:write"])
  @route("/{id}/rotate-secret")
  @post
  rotateSecret(
    /** ID of the notification channel. */
    @path id: ResourceId,
  ):
    | PagerOk<NotificationChannelWithSecret>
    | PagerNotFound
    | PagerConflict
    | PagerCommonErrors;

  /**
   * List the notifications of a channel. The order is `createdAt` descending, then `id` descending.
   * The log has no webhook URL and no address. The page token is opaque. A token of another operation gives 400 `invalid_page_token`.
   * Error code of `NotFound`: `notification_channel_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:channel:read"])
  @route("/{id}/notifications")
  @list
  @get
  listNotifications(
    /** ID of the notification channel. */
    @path id: ResourceId,

    ...CursorPageParams,
  ): PagerOk<NotificationPage> | PagerNotFound | PagerCommonErrors;
}

/** Operations on the notifications of an alert. */
@route("/v1/alerts/{id}/notifications")
interface Notifications {
  /**
   * List the notifications of an alert. The order is `createdAt` descending, then `id` descending.
   * The log has no webhook URL and no address. The page token is opaque. A token of another operation gives 400 `invalid_page_token`.
   * Error code of `NotFound`: `alert_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["pager:alert:read"])
  @list
  @get
  list(
    /** ID of the alert. */
    @path id: ResourceId,

    ...CursorPageParams,
  ): PagerOk<NotificationPage> | PagerNotFound | PagerCommonErrors;
}
