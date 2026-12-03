import "@typespec/http";
import "@typespec/openapi";
import "../models";

using Http;
using OpenAPI;

namespace Constellation.Helpdesk;

/** Public operations of the web form channel. They have no platform token. */
@route("/v1/public/web-form")
interface WebForm {
  /**
   * Make a new proof-of-work challenge for the web form. The format is the ALTCHA format.
   * The operation has no platform token. Each call gives a new challenge. The salt has the expiry time of the challenge.
   * The helpdesk sends the algorithm `SHA-256` in this release. A client must accept an unknown algorithm, and shows an error if it cannot compute it.
   * The service can answer a CORS preflight request. It answers only for the origins that the operator allows, and with no credentials.
   * Error code of `NotFound`: `web_form_disabled`. Error code of `TooManyRequests`: `rate_limited`, with `Retry-After`.
   * The limit of the 429 is for each client IP address. The client IP address is the connection peer address.
   * The service uses a forwarded header, for example `X-Forwarded-For`, only from proxies that the operator configures.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @useAuth(NoAuth)
  @extension("x-public-operation", true)
  @route("/challenges")
  @post
  createChallenge():
    | WebFormChallengeResponse
    | HelpdeskNotFound
    | HelpdeskTooManyRequests
    | HelpdeskInternalServerError
    | HelpdeskServiceUnavailable;

  /**
   * Send a request from the public web form. The service makes a ticket with the channel `web`.
   * The operation has no platform token. The response is 202 with no body. It has no ticket number.
   * The service does the checks in this order: (1) The web form is on, else 404 `web_form_disabled`.
   * (2) The body size, a maximum of 64 KiB, else 413 `content_too_large`. (3) The rate limit for each client IP address, else 429 `rate_limited`.
   * The client IP address is the connection peer address. The service uses a forwarded header, for example `X-Forwarded-For`, only from proxies that the operator configures.
   * (4) The media type `application/json`, else 415. (5) The decode and the schema, else 422 `validation_failed`.
   * (6) The proof, else 422 `invalid_proof`. This also applies to an expired challenge and to a challenge of an earlier request. The problem does not say which.
   * (7) The hidden field `website`. A value gives 202 with no ticket, no audit entry, and no event. The response is the same as for a valid request.
   * (8) The limits for each email address and for all web tickets, else 429 `rate_limited`. Then the service makes the ticket.
   * The email address is not verified. A person can type any address. The message has the kind `customer_web` and `senderVerified` `false`. A client must show a warning.
   * A reply email to a `web` ticket does not copy the submitted `subject`. The service uses a fixed subject. The agent client shows a warning that the address is not verified.
   * A new ticket writes the events `helpdesk.customer.created` (only for a new customer), `helpdesk.ticket.created`, and `helpdesk.message.received` (`channel` `web`, `ticketCreated` `true`). The event actor is the service actor.
   * It writes the audit entries `helpdesk:customer:create` (only for a new customer) and `helpdesk:ticket:create`. The audit actor is `system`. The details are `channel` `web` and `messageId`.
   * The service can answer a CORS preflight request. It answers only for the origins that the operator allows, and with no credentials.
   * A 429 has `Retry-After`. The problem does not give the limit or the key.
   * Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
   * Error code of `ServiceUnavailable`: `unavailable`. It has `Retry-After` when the database is not available.
   */
  @useAuth(NoAuth)
  @extension("x-public-operation", true)
  @route("/submissions")
  @post
  submit(
    @header contentType: "application/json",
    @body submission: WebFormSubmission,
  ):
    | WebFormAcceptedResponse
    | HelpdeskNotFound
    | HelpdeskContentTooLarge
    | HelpdeskUnsupportedMediaType
    | HelpdeskUnprocessableContent
    | HelpdeskTooManyRequests
    | HelpdeskInternalServerError
    | HelpdeskServiceUnavailable;
}
