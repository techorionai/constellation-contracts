using Http;
using OpenAPI;

namespace Constellation.Helpdesk;

/** Operations on the messages of a ticket. */
@route("/v1/tickets/{ticketId}")
interface TicketMessages {
  /**
   * List the messages of a ticket. The order is `createdAt` ascending, then `id` ascending.
   * `pageSize` has a maximum of 50 and a default of 20, because each `text` can have 262144 characters.
   * The page token is opaque. A token of another operation gives 400 `invalid_page_token`.
   * A parameter value that is not valid gives 400 `invalid_parameter`.
   * Error code of `NotFound`: `ticket_not_found`.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * The 429 response has `Retry-After`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:read"])
  @list
  @route("/messages")
  @get
  list(
    /** ID of the ticket. */
    @path ticketId: ResourceId,

    ...TicketMessagePageParams,
  ):
    | TicketMessagePageResponse
    | HelpdeskNotFound
    | HelpdeskTooManyRequests
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;

  /**
   * Send a reply to the customer of a ticket. The service sends the email in the background, with retries, and does not wait for the email service.
   * The response is 202 with the new message. The `deliveryStatus` is `pending`.
   * The header `Idempotency-Key` is optional. The service keeps a key for each caller principal (the `sub` of the token) for 24 hours.
   * The same key with the same request (path parameters and body) returns the first 202 response.
   * The same key with a different request, for example a different `ticketId` or a different body, gives 422 `idempotency_key_reused`.
   * A retry with the same key while the first request is in progress gives 409 `idempotency_request_in_progress`. This 409 response has `Retry-After`. The 409 response `ticket_closed` has none.
   * A ticket with the status `closed` gives 409 `ticket_closed`.
   * Error code of `NotFound`: `ticket_not_found`. Error code of `UnprocessableContent`: `validation_failed` or `idempotency_key_reused`.
   * The audit action is `helpdesk:ticket:reply`.
   * A reply email to a ticket with the channel `web` does not copy the subject that the customer submitted. The service uses a fixed subject.
   * The email address of a `web` ticket is not verified. The agent client must show a warning that the address is not verified.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * The 429 response has `Retry-After`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @extension("x-required-scopes", #["helpdesk:ticket:reply"])
  @route("/replies")
  @post
  reply(
    /** ID of the ticket. */
    @path ticketId: ResourceId,

    ...IdempotencyKeyHeader,
    @body reply: TicketReplyCreate,
  ):
    | TicketMessageAcceptedResponse
    | HelpdeskNotFound
    | HelpdeskConflict
    | HelpdeskRequestInProgress
    | HelpdeskUnprocessableContent
    | HelpdeskTooManyRequests
    | HelpdeskServiceUnavailable
    | HelpdeskCommonErrors;
}
