# Conventions

This file gives the rules for the TypeSpec files in this repository. Read `docs/usage.md` for the steps to change a contract and to use a generated file. Read `docs/typespec-guide.md` for the TypeSpec language.

## Layout

```txt
constellation-contracts/
|---- .github/workflows/ci.yml
|---- docs/
|---- generated/openapi/        Generated OpenAPI files. Do not edit by hand.
|---- generated/event-types/    Generated event type registration files. Do not edit by hand.
|---- scripts/                  Lint script and event type script
|---- lib/                      Shared models for all services
|---- services/                 One folder for each service
|---- test/                     Tests, fixtures, and example documents
|---- main.tsp                  Imports ./lib and each services/<name>/main.tsp
|---- tspconfig.yaml
|---- package.json
```

All library files use the blockless namespace `namespace Constellation.Common;`. A service file uses `using Constellation.Common;`.

## Commands

| Command | Use |
| ------- | --- |
| `npm ci` | Install the exact package versions. |
| `npm run format` | Format all `.tsp` files. |
| `npm run build` | Compile with warnings as errors. Write the files in `generated/openapi/`. Then write the files in `generated/event-types/`. |
| `npm run lint` | Compile with no output. Check the format. |
| `npm test` | Run the tests. |

## Naming rules

- Service namespace: `Constellation.<Service>`, for example `Constellation.Identity`. Folder: `services/<service>/`.
- A service namespace does not change after its first release. A new name changes the file name and breaks the URL of each consumer.
- Route prefix: `/v1` on each service namespace. A service that has OAuth endpoints puts `@route("/v1/<resource>")` on each interface in place of the namespace prefix. Read the "OAuth endpoints" section.
- Models and enums: PascalCase. Properties and query parameters: camelCase. String literal values: lower snake case. File names: kebab case.
- Each model, property, and operation has a doc comment (`/** */`).
- Each operation returns its success type or types, plus the error union that applies.
- A list operation uses the shared pagination models and `@list`.
- A page model is a named model, for example `model TicketPage is CursorPage<Ticket>;`. The emitter gives a generic name to an unnamed template instance.
- A CloudEvent model is a named model, for example `model TicketCreatedEvent is CloudEvent<TicketCreated>;`.
- Each shared model in `lib/` has the decorator `@friendlyName`. Then the OpenAPI schema name does not have the prefix `Constellation.Common.` in the file of a service.

## File organization rules

The specs must stay short and easy to read. One file has one topic. These rules apply to `lib/` and to `services/`.

Layout of one service:

```txt
services/<service>/
|---- main.tsp                 The service entry point. Imports and the service namespace only.
|---- models/
|------- main.tsp              Imports each model file
|------- <resource>.tsp        The models, enums, and unions of one resource
|---- operations/
|------- main.tsp              Imports each operation file
|------- <resource>.tsp        One interface with the operations of one resource
|---- events/                  Only if the service publishes events
|------- main.tsp
|------- <resource>.tsp        The event data models of one resource, and the named CloudEvent models
|---- manifest.json            Only if the service has permissions. The permission keys and the default roles.
```

Example of a service entry point:

```tsp
import "@typespec/http";
import "../../lib";
import "./models";
import "./operations";

using Http;

/** The identity service API. */
@service(#{ title: "Constellation Identity" })
@route("/v1")
namespace Constellation.Identity;
```

Example of an operation file:

```tsp
namespace Constellation.Identity;

/** Operations on users. */
@route("/users")
interface Users {
  /** List the users. */
  @list @get list(...CursorPageParams): UserPage | CommonErrors;

  /** Get one user. */
  @get get(@path id: string): User | NotFound | CommonErrors;
}
```

Rules:

1. The `main.tsp` file of a service or a folder has only `import`, `using`, decorators, doc comments, and the namespace statement. It has no `model`, `op`, `interface`, `enum`, `union`, `scalar`, or `alias`.
2. One `<resource>.tsp` file has one resource. The file name is the resource name in kebab case, for example `api-token.tsp`.
3. All operations of one resource are in one `interface`. The interface has the `@route` of the resource. The operation IDs then have the form `<Interface>_<operation>`, for example `Users_list`.
4. All files of one service use the blockless namespace `namespace Constellation.<Service>;`. A service does not use sub-namespaces. Then the schema names and the operation IDs stay short.
5. A `.tsp` file has a maximum of 250 lines. If a resource file has more lines, divide it by subtopic, for example `ticket.tsp` and `ticket-sla.tsp`. Do not make one file for each model.
6. A model that two or more resources use goes in `models/shared.tsp` of the service. A model that two or more services use goes in `lib/`.
7. The files in `lib/` follow the same rules. `lib/main.tsp` has only imports, and each other file has one topic.
8. A service namespace must not import another service namespace. Shared types go in `lib/`.

The tests enforce rules 1 and 5.

## Add a service

1. Make the folder `services/<service>/` with the files of the layout above.
2. Add `import "./services/<service>/main.tsp";` to the root `main.tsp`.
3. Run `npm run format`, `npm run build`, `npm run lint`, and `npm test`.
4. Commit the `.tsp` files and the new file in `generated/openapi/` in the same commit.

The build writes one OpenAPI file for each `@service` namespace. The file name is `<namespace>.openapi.yaml`, for example `Constellation.Identity.openapi.yaml`. Each service file is complete. It has a copy of each shared model that the service uses. A consumer needs only the file of its service.

This is a complete example of a small service. The tests compile it.

```tsp example
import "@typespec/http";
import "./lib";

using Http;
using Constellation.Common;

/** The tickets service API. */
@service(#{ title: "Constellation Tickets" })
@route("/v1")
namespace Constellation.Tickets;

/** A ticket. */
model Ticket {
  /** ID of the ticket. */
  id: string;

  /** Title of the ticket. */
  title: string;
}

/** One page of tickets. */
model TicketPage is CursorPage<Ticket>;

/** Operations on tickets. */
@route("/tickets")
interface Tickets {
  /** List the tickets. */
  @list
  @get
  list(...CursorPageParams): TicketPage | CommonErrors;

  /** Get one ticket. */
  @get
  get(@path id: string): Ticket | NotFound | CommonErrors;
}
```

## Security

- An API with authentication declares the scheme `BearerAuth` with `@useAuth(BearerAuth)` on the service namespace. All operations then need a bearer access token.
- An operation with no authentication has `@useAuth(NoAuth)`. Examples: discovery documents and the OAuth token endpoint.
- An operation has the extension `x-public-operation: true` if and only if it has `@useAuth(NoAuth)`. A public operation has no `x-required-scopes`. A service that reads the scope table uses the extension to tell a public operation from an operation with a missing scope. A public operation of a service must have its own abuse controls, for example a rate limit.
- A protected operation lists the permissions that it needs in the extension `x-required-scopes`. The value is an array of `PermissionKey` values. OpenAPI scope lists are static, but permission keys are dynamic, so the extension carries them. An operation that needs no permission has an empty array. A list with more than one key means that the token must have all of them. The call fails with 403 if the token lacks one key.
- A response that has a token, a secret, or personal data has the headers `Cache-Control: no-store` and `Pragma: no-cache`. The error responses of the operation have them too, because an error body can have personal data.
- A request does not put personal data (for example an email address) in the path or in the query, because logs and traces keep the URL. An operation that finds a resource by personal data is a `POST` with the data in the body, for example `POST /v1/customers:lookup`.
- The access token claim `app` is the key of the app of a service client. It is not the audience. Only tokens from the client credentials grant have it, with `principal_type` `service`. Exchange tokens, user tokens, and API tokens do not have it. A verifier uses `app` only when `principal_type` is `service`.
- The access token `scope` claim has permission keys only. The type `ScopeString` holds them. OIDC scopes (`openid`, `profile`, `email`, `offline_access`) go only in the request `scope` of an authorize or token operation. The type `RequestScopeString` holds them.

This is a complete example. The tests compile it.

```tsp example
import "@typespec/http";
import "@typespec/openapi";
import "./lib";

using Http;
using OpenAPI;
using Constellation.Common;

/** The notes service API. */
@service(#{ title: "Constellation Notes" })
@useAuth(BearerAuth)
namespace Constellation.Notes;

/** A note. */
model Note {
  /** ID of the note. */
  id: string;
}

/** Operations on notes. */
@route("/v1/notes")
interface Notes {
  /** Get one note. */
  @extension("x-required-scopes", #["notes:note:read"])
  @route("/{id}")
  @get
  get(@path id: string): Note | NotFound | CommonErrors;
}
```

## OAuth endpoints

OAuth 2.0 and OIDC clients expect standard paths and standard errors. Thus the OAuth endpoints are an exception to the rules for paths and errors.

- An OAuth or discovery endpoint has the standard path with no `/v1` prefix. Examples: `/oauth/token` and `/.well-known/jwks.json`.
- The error body of an OAuth endpoint is the RFC 6749 form `{error, error_description}` with the content type `application/json`. It is not a `Problem`. A discovery endpoint is an exception for 429 (see below).
- A protected resource endpoint of OAuth, for example `userinfo`, gives a `WWW-Authenticate` header on 401 and 403 (RFC 6750) and no body. It uses the OAuth error body on 429 and 503.
- A discovery endpoint uses the `Problem` body with the code `rate_limited` for 429.
- The field names of an OAuth model are in snake case, as the RFCs require.
- TypeSpec cannot remove a namespace prefix. Thus a service with OAuth endpoints has no `@route` on its namespace. Each interface has its own `@route`. A `/v1` interface uses `@route("/v1/<resource>")`. An OAuth interface uses its standard path.
- All other operations of the service follow the normal rules: `/v1` and `Problem`.

### Authentication methods and step-up

- A user access token and an ID token can have the optional claims `amr` and `auth_time`. `amr` lists the methods of the login of the session. The values are `pwd`, `otp`, `rec`, `hwk`, `user`, `fed`, and `mfa`. A service that needs MFA checks that `amr` contains `mfa`. It does not check the other values. A token with `act` does not satisfy MFA, even if it has `amr`. A service rejects `amr` and `auth_time` of a token with `act`.
- An operation that needs a fresh MFA login gives 401 `ReauthenticationRequired` with the code `reauthentication_required`. The response has the RFC 9470 challenge in the header `WWW-Authenticate`, for example `Bearer error="insufficient_user_authentication", error_description="A fresh MFA login is necessary", max_age="300"`. The parameter `error_description` is optional. The status is 401 as in RFC 9470. It is not 403 as for `insufficient_scope` (RFC 6750).
- A fresh login rule is weaker than the fresh MFA rule. The token needs `auth_time` at most 5 minutes old and the operation does not check `amr` for `mfa`. An operation with this rule also gives 401 `ReauthenticationRequired` with the code `reauthentication_required`. The `error_description` is "A fresh login is necessary". A token with no `auth_time` or with `act` does not satisfy the rule.
- A client reads the `error` parameter of `WWW-Authenticate`. For `insufficient_user_authentication`, the client does not refresh the token, because a refresh keeps the old `auth_time` and `amr`. The client starts a new authorization request with `max_age` and `prompt=login`.
- A browser ceremony, for example the TOTP enrollment, the passkey registration, the passkey login, the upstream login, the upstream link flow, the upstream invite flow, or the display of recovery codes, is a hosted page of the service. It is outside the contract, like `/login` and `/setup`.

### Token exchange

The token endpoint accepts the grant `urn:ietf:params:oauth:grant-type:token-exchange` (RFC 8693). The request has the fields `subject_token`, `subject_token_type`, `audience`, and `scope`. It can also have `actor_token`, `actor_token_type`, and `requested_token_type`. `actor_token` and `actor_token_type` go together. The response has `issued_token_type`.

| Rule | Error code |
| ---- | ---------- |
| Only a service client with `private_key_jwt` can use the grant. | `invalid_client` (401) |
| The client needs the permission `identity:token:exchange`. | `unauthorized_client` |
| A repeated parameter, a missing required parameter, or only one of `actor_token` and `actor_token_type`. | `invalid_request` |
| A token type that is not the access token URI (or the agent ID URI for the actor). | `unsupported_token_type` |
| The subject token is not a valid user access token. It has `act`, it is expired, or its user is disabled. Its `aud` is not the `app` of the authenticated client. The agent does not exist, is disabled, or belongs to another client. | `invalid_grant` |
| `audience` is not one app key, or it is `identity`. | `invalid_target` |
| A requested scope is not in the permissions of the user, intersected with the permissions of the agent if there is an actor. An OIDC scope (`openid`, `profile`, `email`, `offline_access`). A scope that does not start with `<audience>:`. | `invalid_scope` |

The new token has `sub` of the user. If there is an actor, it has `act` with `principal_type` `agent`. Its `exp` is not later than the `exp` of the subject token. The new token has no `amr` and no `auth_time`. The response has no `refresh_token` and no `id_token`. The actor token is the ID of an agent, not a signed token. The security comes from the client authentication and the binding of the agent to its client.

A custom token type URI has the form `urn:constellation:params:oauth:token-type:<name>`.

### Introspection

`POST /oauth/introspect` (RFC 7662) is only for a service client with `private_key_jwt`. Any other caller gets 401 `invalid_client` and learns nothing about the token. The response is `{active:false}` for an unknown, expired, or revoked token, for a token of a disabled user, and for a token with no scope for the caller app. For an active token, `scope` is the stored scope, intersected with the current permissions of the user, and then limited to the scopes that start with `<caller app>:`. If the result is empty, the response is `{active:false}`.

### API tokens and self-service operations

- A personal API token has the format `cpat_` followed by 43 base64url characters. A service finds an API token by this prefix. The scope of an API token is a `ScopeString`. It has no OIDC scope.
- An operation under `/v1/me/` that changes self-service data needs a user access token with no `act`. Other tokens get 403 with the code `user_token_required`.
- The error `scope_not_granted` lists each key in an entry of `errors`. Each entry has `field` `/scope`, `code` `scope_not_granted`, and a `message` that names the key.
- An implicit role (`service` and `user` in the identity manifest) is in the manifest and has no database row. An API shows it with the source `config`.

## Form bodies

A request body of type `application/x-www-form-urlencoded` uses `@header contentType: "application/x-www-form-urlencoded"` and `@body` with a model. The OAuth token, revoke, and introspect operations are examples. Keep the form models open, so that a later release can add a field.

## Manifest files

A consumer copies files from a release tag. A TypeSpec constant is not in the generated OpenAPI file. Thus a service with a fixed permission manifest keeps it in `services/<service>/manifest.json`. The file must be valid against `PermissionManifest`. The service embeds a copy of the file. The identity service uses `services/identity/manifest.json`. A service with typed event data also has the generated file `generated/event-types/<service>.event-types.json`. A consumer copies it from the same tag. See "Typed event data".

## Shared models

| Model | File | Use it when |
| ----- | ---- | ----------- |
| `Problem` and the status models | `lib/errors.tsp` | An operation returns an error. |
| `CommonErrors` | `lib/errors.tsp` | An operation returns 400, 401, 403, and 500. Add the other status models that apply. |
| `CursorPageParams` and `CursorPage<T>` | `lib/pagination.tsp` | An operation lists resources. |
| `CloudEvent<T>`, `CloudEventEnvelope`, `EventType`, `PrincipalType` | `lib/events.tsp` | A service publishes an event, or an event relay handles an event of unknown type. |
| `LinkTemplate`, `LinkTemplateSet`, `ResourceType` | `lib/links.tsp` | An application maps resource types to URLs. |
| `PermissionManifest`, `PermissionDefinition`, `RoleDefinition`, `AppKey`, `PermissionKey`, `RoleKey` | `lib/permissions.tsp` | A service publishes its permissions and default roles. |
| `EventTypeRegistration`, `EventTypeDefinition` | `lib/event-types.tsp` | A service registers its event types with the events service. |
| `AuditEntryData`, `AuditTarget`, `AuditTargetType`, `AuditResult`, `AuditRecordedEvent` | `lib/audit.tsp` | A service writes an audit entry, or the audit service reads one. |
| `AccessTokenClaims`, `ActorClaim`, `ScopeString`, `RequestScopeString`, `RoleRef`, `AppKeyList` | `lib/auth.tsp` | A service or a client reads or checks an access token, a scope list, or a role reference. |

Do not use visibility decorators in the shared models. Then each model has one schema name.

This is a complete example of a named event model. The tests compile it.

```tsp example
import "./lib";

using Constellation.Common;

namespace Constellation.Tickets;

/** Data of the ticket created event. */
model TicketCreated {
  /** ID of the ticket. */
  ticketId: string;
}

/** The ticket created event. */
model TicketCreatedEvent is CloudEvent<TicketCreated>;
```

A resource with no UUID, for example a policy for each priority, uses a fixed key in the `subject`. This example has the `@@pattern` line of `SlaPolicyUpdatedEvent`. The tests compile it.

```tsp example
import "./lib";

using Constellation.Common;

namespace Constellation.Policies;

/** Data of the policy updated event. */
model PolicyUpdated {
  /** Priority of the policy. */
  priority: string;
}

/** The policy updated event. The `subject` is `sla-policies/<priority>`. */
model PolicyUpdatedEvent is CloudEvent<PolicyUpdated>;

@@pattern(PolicyUpdatedEvent.subject, "^sla-policies/(low|normal|high|urgent)$");
```

## Errors (RFC 9457)

An error response has the content type `application/problem+json`. The body is a `Problem`.

| Model | Status |
| ----- | ------ |
| `BadRequest` | 400 |
| `Unauthorized` | 401 |
| `Forbidden` | 403 |
| `NotFound` | 404 |
| `Conflict` | 409 |
| `ContentTooLarge` | 413 |
| `UnprocessableContent` | 422 |
| `TooManyRequests` | 429 |
| `InternalServerError` | 500 |
| `ServiceUnavailable` | 503 |

- `Problem.code` is a stable code that a machine can read, in lower snake case, with a maximum of 64 characters. Example: `ticket_not_found`.
- `Problem.errors` has the `FieldError` items of a validation error. `FieldError.field` is a JSON Pointer to the incorrect value.
- `Forbidden.missingScopes` has the permission keys that the principal lacks. An agent uses it to ask the user for approval.
- `TooManyRequests` has the `Retry-After` header.
- `ServiceUnavailable` can have the optional `Retry-After` header.
- `ContentTooLarge` has the code `content_too_large`. The operator of the service sets the body limit.
- A server can reject an expired or incorrect page token with `BadRequest` and the code `invalid_page_token`.
- A server rejects a query parameter that breaks its rule with `BadRequest` and the code `invalid_parameter`.

Rules for the content of an error:

- `title` and `detail` contain no internal data. Examples of internal data: stack traces, SQL text, file paths, host names, and tokens.
- `instance` contains no personal data and no secret.
- A 500 or 503 response gives only a general `detail`, plus `requestId` and `traceId`. An operator uses these IDs to find the full error in the logs and traces.

## Rate limits

- An operation that the service limits declares 429 with the required header `Retry-After`.
- The body follows the family of the operation. An `/oauth/*` JSON operation uses the OAuth error body. A browser page uses `HtmlPage` content. A `/v1` or discovery operation uses `Problem` with the code `rate_limited`.
- `Retry-After` is an integer number of seconds (RFC 9110 delay-seconds). The identity service sends a value of 1 or more. A client accepts 0 and treats it as 1.
- A client must not try again before `Retry-After`.
- A new public operation must declare 429.
- A concurrency limit of one operation can use its own `Problem` code, for example `too_many_exports`. It has the required `Retry-After` and the other rules of this section.
- The 429 or 503 status, the body (`detail`, `error_description`), and `Retry-After` do not change when a `client_id` or a user exists or does not exist. The response does not give the limit key, the limit value, or the remaining requests.

## Provider webhooks

A provider webhook is an operation that an external provider calls to send a notification to a service. The email service has one: `ProviderNotifications_receive`.

- The operation has `@useAuth(NoAuth)`, because a provider does not send a bearer token. The emitter writes `security: [{}]`.
- The path has the provider key as a parameter, for example `/v1/provider-notifications/{provider}`. The key is a value of the service configuration. It is a scalar with a pattern and not an enum, so a new provider needs no contract change.
- The service checks the authenticity of each request. The configured provider adapter selects the check method. A request that fails the check gives a short 403 `notification_refused`. The problem does not say which check failed. A provider key that the configuration does not have gives the same 403, so a caller cannot find the configured keys.
- The service does the checks in this order: the limit of the body size, the rate limit, the provider key, the authenticity, the decode. The service never decodes a body before the authenticity check passes.
- The service limits the requests for each source IP address and for each provider key, because the caller has no `client_id`. The limit applies before the service reads the body and before the authenticity check.
- The service refuses a notification that is older than a configured time window. The service keeps the IDs of received notifications for at least that window. A repeated ID gives 204 and changes no state.
- The operation writes an audit entry for each change that a notification makes, with the actor `system`. The service writes a security log entry and a metric for each 403 refusal.
- The 403 response uses its own description, because the request has no principal.
- The operation gives 204 also for a duplicate notification and for a notification that the service ignores. A provider then does not send the notification again.
- The operation declares 429 with the required header `Retry-After`.
- The contract has no provider-specific header, property, parameter, enum value, or description. The service reads the request headers from the HTTP request, outside the generated parameters. The provider scan test of the email contract (U12 of the email service tests) checks this rule with an empty allow list.
- Limits: a new provider that sends a `POST` with a `text/plain` body and accepts 204 needs no contract change. A provider with a different content type, or with a `GET` challenge, needs a MINOR contract change.

## Intake webhooks

An intake webhook is an operation that an external system calls to send alerts or events with a JSON body. The pager service has one: `GrafanaIntake_receive`. A later intake, for example for Alertmanager, uses the same rules. The rules of "Provider webhooks" apply, with the changes in this section.

- The operation has `@useAuth(NoAuth)`. The emitter writes `security: [{}]`. The contract has no second bearer scheme, because a generated client would send a platform token.
- The caller sends a static bearer token for each source: `Authorization: Bearer <token>`. The service reads the header from the HTTP request. The header is not a generated parameter. An admin creates the token with the operation that makes the alert source. The service shows the token one time and stores only its SHA-256 hash.
- The token selects the source. The kind of the source must be the kind of the intake path. Else the service gives the same 401 `invalid_intake_token`, so a caller does not learn which sources exist.
- The body is JSON. The operation has `@header contentType: "application/json"`.
- The service does the checks in this order: (1) the body size, 413. (2) the rate limit for each client IP address, 429. (3) the token, 401 `invalid_intake_token` with `WWW-Authenticate: Bearer`. (4) the rate limit for each source, 429. (5) the media type, 415. (6) the decode, 400. (7) the payload version, 422. (8) the item count, 422. The service decodes the body only after the token check.
- A 401 refusal writes a security log entry and a metric with the reason. It writes no audit entry. The problem does not say if the token is unknown, expired, or for another kind. The reason in the log entry and the metric is only a code: `unknown`, `expired`, or `wrong_kind`. The token, its hash, and the `Authorization` header value are not in logs, spans, metrics, or error bodies.
- An accepted intake with no principal writes its audit entries with the actor `system`. Each entry has the ID of the source and `token: current` or `token: previous`.
- The success response is 204. Each response, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`.
- The payload model is open (`additionalProperties` is true), because the sender can add fields. The doc comment of the operation lists the fields that the service reads.
- The operation declares 429 with the required header `Retry-After`.

```tsp example
import "@typespec/http";
import "./lib";

using Http;
using Constellation.Common;

/** The sensors service API. */
@service(#{ title: "Constellation Sensors" })
namespace Constellation.Sensors;

/** A reading that a sensor gateway sends. The model is open. */
model Reading {
  /** Version of the payload. */
  version: string;

  ...Record<unknown>;
}

/** The token is not valid. The response has the header `WWW-Authenticate: Bearer`. */
@error
model InvalidIntakeToken {
  ...Unauthorized;

  /** Challenge. */
  @header("WWW-Authenticate") wwwAuthenticate: string;
}

/** Operations for sensor gateways. */
@route("/v1/intake")
interface Intake {
  /** Receive a reading. The gateway sends `Authorization: Bearer <token>`. */
  @useAuth(NoAuth)
  @route("/sensors")
  @post
  receive(@header contentType: "application/json", @body reading: Reading):
    | { @statusCode statusCode: 204; }
    | InvalidIntakeToken
    | TooManyRequests;
}
```

## Idempotency-Key

An operation that sends a message can accept the optional request header `Idempotency-Key`. The email operation `Messages_send` is the first one. The helpdesk operation `TicketMessages_reply` is another. Another service can use the same rules.

- The key has 1 to 255 printable ASCII characters.
- The scope of a key is the caller principal (the `sub` of the token). For an app token, this is the caller app. The service keeps a key for 24 hours.
- The same key with the same request (path parameters and body) returns the first result with the first status code.
- The same key with a different request (a different path parameter or a different body) gives 422 `idempotency_key_reused`.
- A retry with the same key while the first request is in progress gives 409 `idempotency_request_in_progress` with `Retry-After`.
- The header model is in the `models/shared.tsp` file of the service. It is not in `lib/`.

## Clear optional fields

A merge `PATCH` cannot clear an optional field. A field that is not present does not change. Do not use `nullable` to clear a field. A client such as an MCP tool converter can refuse `nullable`.

- To clear optional fields, add a sub-resource with a full replacement `PUT`. The body replaces the full state. A field that is not present is cleared. The body `{}` clears all fields.
- The response of the `PUT` is the full parent resource.
- The `PUT` is idempotent. A request with no real change returns 200 and writes no event and no audit entry.
- Examples: `Tickets_assign` (`PUT /v1/tickets/{ticketId}/assignment`) and `SlaPolicies_update`.

```tsp example
import "@typespec/http";

using Http;

namespace Constellation.Tickets;

/** The owner of a ticket. */
model TicketOwner {
  /** ID of the team. */
  teamId?: string;

  /** ID of the person. */
  assigneeId?: string;
}

/** Operations on the owner of a ticket. */
@route("/v1/tickets/{ticketId}/owner")
interface TicketOwners {
  /** Replace the owner. A field that is not in the body is cleared. */
  @put
  replace(
    /** ID of the ticket. */
    @path ticketId: string,

    @body owner: TicketOwner,
  ): TicketOwner;
}
```

## Pagination

- The pagination is cursor based. Offset pagination is not allowed.
- `pageToken` is an opaque token with a maximum of 1024 characters. A client must not parse it.
- `pageSize` is from 1 to 200. The default is 50. The list of registrations is an exception: its `pageSize` is from 1 to 10, and the default is 10.
- `nextPageToken` has no value on the last page.

## Time range filters

- A list operation with a time range uses the query parameters `from` and `to`, both `utcDateTime`.
- `from` is inclusive and `to` is exclusive. Two ranges then join with no gap and no overlap.
- `from` must be before `to`. Else the service gives 400 `invalid_parameter`.

## CSV responses

- A CSV operation has an inline string body with the content type `text/csv` (RFC 4180, with a header row).
- The doc comment of the operation gives the column order.
- A cell that starts with `=`, `+`, `-`, `@`, a tab, or a carriage return gets a `'` in front. This stops formula injection in a spreadsheet.
- Each field is in double quotes, and a `"` in a field becomes `""`.
- A field that starts with `=`, `+`, `-`, `@`, a tab, a carriage return, or a line feed gets a `'` in front. The rule applies to all columns. This stops formula injection in a spreadsheet.
- Producers must remove or escape control characters and bidirectional control characters in free text.
- The operation sets `Content-Disposition` to an `attachment` value and `X-Content-Type-Options` to `nosniff`. The response models declare both headers, and the generated file shows them.

## Binary download responses

- A binary operation has a body of type `bytes` and an explicit content type. The response models declare the content type and the headers below.
- The operation sets `Content-Disposition` to an `attachment` value and `X-Content-Type-Options` to `nosniff`.
- Exception: a raw email message uses the content type `message/rfc822` (RFC 2046), with `Content-Disposition: attachment` and `X-Content-Type-Options: nosniff`. The service sets this type. The sender does not set it.
- Content from a third party uses the content type `application/octet-stream`. The declared type of the sender is only in a metadata field. A consumer must not use it as the content type of a response. A browser must not render the content.
- A file name from a third party has a safe form. The service deletes each path part (all text up to the last slash or backslash), each control character, each format character, each line or paragraph separator, and each `"`. The service removes leading dots and trailing dots and spaces. If no text remains, or the name is only dots or a reserved device name (for example `CON`), the service uses a fixed name. The schema of the name field has a pattern that excludes these characters. `filename*` uses the RFC 8187 encoding (RFC 6266).
- The doc comment of the operation gives the file name rule. The email inbound operations are an example.

## Keys and limits

| Type | Pattern | Maximum length | Example |
| ---- | ------- | -------------- | ------- |
| `AppKey` | `^[a-z][a-z0-9_]*$` | 32 | `customer_portal` |
| `PermissionKey` | `<app>:<resource>:<action>`, each segment `[a-z][a-z0-9_]*`. The one exception is `identity:admin`. | 128 | `helpdesk:ticket:write` |
| `RoleKey` | `^[a-z][a-z0-9_]*$` | 64 | `agent_admin` |
| `ResourceType` | `^[a-z][a-z0-9_]*$` | 64 | `ticket` |
| `EventType` | Three or more segments, each `[a-z][a-z0-9_]*`, with a dot between the segments | 128 | `helpdesk.ticket.created` |

All key segments use lower snake case. Thus each `AppKey` is a valid first segment of a `PermissionKey` and of an `EventType`. The identity service and the events service do the semantic checks. Example: each permission key starts with the `app` of its manifest.

## CloudEvents attributes

The event envelope follows CloudEvents 1.0 in JSON format.

| Attribute | Required | Rule |
| --------- | -------- | ---- |
| `specversion` | Yes | Always `1.0`. |
| `id` | Yes | Unique for each `source`. From 1 to 128 characters. |
| `source` | Yes | URI reference, for example `/helpdesk`. From 1 to 256 characters. |
| `type` | Yes | An `EventType`. |
| `time` | Yes | Date and time in UTC. |
| `subject` | No | ID of the resource, for example the ticket ID. From 1 to 256 characters. |
| `datacontenttype` | Yes | Always `application/json`. |
| `dataschema` | No | URI of the schema of `data`. |
| `data` | Yes | The data of the event. |
| `actor` | Yes | The `sub` of the token: the ID of the principal. From 1 to 128 characters. |
| `actortype` | Yes | `user`, `agent`, `service`, or `workflow`. |
| `act` | No | The `act` of the token: the agent that acts for the user. From 1 to 128 characters. Set it together with `acttype`. |
| `acttype` | No | The type of the principal in `act`. Set it together with `act`. |
| `traceparent` | No | W3C trace context, in the form `00-<32 hex>-<16 hex>-<2 hex>` with lowercase hex digits. |

`act` and `acttype` go together. A producer sets both or neither. The schema cannot express this rule. The producer sets `actor`, `actortype`, `act`, and `acttype` from the verified principal of the request. It never sets them from request data. The outbox of `constellation-platform-go` does this. The outbox writer refuses an event that has only one of `act` and `acttype`.

An event can have no request principal. Examples are an event of a timer, or an event of a consumer that reacts to another event. Then the producer sets `actor` to the client ID of the producer service and `actortype` to `service`. A consumer does not copy `actor` from the event that it reacts to.

A CloudEvents extension name has only lowercase letters and digits, with a maximum of 20 characters.

## Event transport

- A service writes its events to its outbox in the business transaction. Events do not go through the events service.
- The relay of `constellation-platform-go` adds the events to the Valkey stream `events.stream:<app>`. Each stream entry has one field `event`. Its value is the CloudEvent in JSON.
- The name of a consumer group is the app key of the consumer, or `<app>.<name>`.
- Delivery is at least once. The order is not guaranteed. A consumer removes duplicates by `source` and `id`.

## Event type registration

A service registers its event types with the events service (`PUT /v1/event-type-registrations/{app}`). The events service keeps the central event catalog. A client reads it with `GET /v1/event-types`.

- The caller must be a service client. The token has `principal_type` `service` and the `app` claim. The `app` claim, `{app}`, and the body `app` must be equal. Else the events service gives 422 `registration_app_mismatch`.
- The `aud` claim of the token must be the single value `events`. An array of audiences, even `["events"]`, gives 401. This stops the replay of a token that was issued for more than one audience.
- The order of the checks is: 401, 403, 413, 422 `registration_app_mismatch`, then the content checks. The content checks give all errors in one 422.
- `source` must be `/<app>`. Each `type` must start with `<app>.` and occur one time. `eventTypes` has 1 to 200 items. `description` has 1 to 1024 characters. `dataSchema` is a valid JSON Schema draft 2020-12 document with a maximum size of 64 KiB.
- An app has a maximum of 1000 types in the catalog, removed types included. A registration above it gives 422 `limit_exceeded`.
- Each `$ref` and `$dynamicRef` in `dataSchema` is local: its value starts with `#`. A `$id` is not set. The events service and the consumers must not fetch a remote schema. Else the events service gives 422 `invalid_data_schema`.
- `dataSchema` has a maximum nesting depth of 32. A `$ref` must not make a loop. Each `pattern` and each key of `patternProperties` is in the RE2 subset, with no back reference and no look-around. Else the events service gives 422 `invalid_data_schema`.
- The catalog text that a producer sends (`description` and `dataSchema`) is untrusted data. A consumer must escape it before it shows it. An agent or a UI must not treat it as instructions.
- The body has a maximum size that the operator sets. The default is 4 MiB. A larger body gives 413 `content_too_large`.
- The registration is a full replacement, and the last registration wins. A type that is not in the new body stays in the catalog with `removedAt`. A reader of the catalog must not use `removedAt` as a signal that no more events of the type come.
- The same registration again changes nothing.
- The outbox writer of a service refuses a type that is not in the registration of the service. It uses its own registration, not the catalog.
- A change writes an audit entry with the action `events:event_type:register`. The entry has the names of the added, removed, and changed types. A request that fails with 403 writes an entry with the result `denied`.

## Typed event data

A service can give a JSON Schema for the `data` of each of its event types. The helpdesk (`services/helpdesk/events/`) is the first service that does this.

- Each data model has the `@jsonSchema` decorator (`@typespec/json-schema`) and `@friendlyName`. Each event has a named model, for example `model TicketCreatedEvent is CloudEvent<TicketCreatedData>`. The `subject` of an event is `<resources>/<id>`, for example `tickets/<id>`.
- `services/<service>/events/event-types.json` lists the types. Each item has `type`, `description`, and `data` (the name of the data model).
- `npm run build` compiles the TypeSpec files and then runs `scripts/event-types.mjs`. The script makes `generated/event-types/<service>.event-types.json` in the `EventTypeRegistration` format. Its `source` is `/<service>`. The service embeds a copy of the file from a release tag, and sends it to the events service.
- The emitter options are in `tspconfig.yaml`: `file-type: json`, `int64-strategy: number` (an `int64` is a JSON `integer`), and `seal-object-schemas: true`. The emitter output is in `tsp-output/json-schema/` and is not committed.
- The script puts each referenced schema into `$defs`, changes each `$ref` to a local `#/$defs/<name>`, deletes each `$id`, and sets `$schema` to draft 2020-12.
- The script checks the rules of the events service and fails with the type and the rule. A schema has a maximum of 64 KiB. It has no `$id`, and each `$ref` and `$dynamicRef` is local and points to an examined subschema or to an anchor (see the reference rule below). No `pattern` has look-around or a back reference. The script compiles each schema with Ajv (draft 2020-12, strict mode, no `format` checks). Each type starts with `<service>.` and occurs one time. A description has 1 to 1024 characters. A list has 1 to 200 types.
- A schema is closed. Each object schema refuses unknown properties (`unevaluatedProperties`). A new data field needs a MINOR release and a new registration file before the producer sends it.
- A UUID field uses the type `EventResourceId`: `@format("uuid")` and a lowercase pattern in RE2 syntax. Do not reuse `LinkTemplate` or `LinkTemplateSet` in event data. Their patterns use look-ahead.
- A list of changed field names has `@JsonSchema.uniqueItems`.
- Each data model has `@TypeSpec.OpenAPI.extension("additionalProperties", false)`, and the file imports `@typespec/openapi`. Then the OpenAPI data model is closed, as the registration schema is. A shared API model that an event data model uses, for example `InboundVerdicts`, stays open, because it is also an API response model. The registration file closes the nested object.
- Each event model has a subject pattern. Use `@@pattern(<Event>.subject, "^<resources>/<lowercase UUID in RE2>$")` after the model, as in `services/identity/events/events.tsp`. A stricter pattern is a MAJOR change.
- Event data has IDs, numbers, status values, and field names. It has no free text and no personal data (for example no subject, name, email, or phone number). Every service can read all event streams. A consumer reads the details with the API and its own scopes.
- A `Message-ID` header is free text, because it can have a host name or the address of a person. Do not put it in event data. The event `email.inbound.received` has only IDs, numbers, flags, and status values. A consumer reads the headers with the API.
- An update with no real change writes no event and no audit entry.
- An event for a revoke has only IDs and a `reason`. The example is `identity.api_token.revoked`. Its data has `tokenId`, `userId`, and `reason` (a closed list). It has no token value, no hash, no name, and no scope. A new `reason` value is a MINOR change. It needs a new registration file before the producer sends it. A consumer must not refuse an event because of an unknown `reason`.

The depth rule is equal in this script, in `constellation-platform-go` (`eventtypes`), and in `constellation-events`:

- The check goes only into members of three keyword lists. One schema: `items`, `additionalItems`, `additionalProperties`, `unevaluatedItems`, `unevaluatedProperties`, `contains`, `propertyNames`, `not`, `if`, `then`, `else`, `contentSchema`. A list of schemas: `allOf`, `anyOf`, `oneOf`, `prefixItems`, `items`. A map of schemas: `properties`, `patternProperties`, `$defs`, `definitions`, `dependentSchemas`.
- The check does not go into `const`, `enum`, `default`, `examples`, or an unknown keyword.
- The root has depth 1. Each step into a member of a keyword adds 1. For a map keyword, `properties` and then `a` is one step. A depth of more than 32 is refused. The `$id` check applies in each examined subschema in the same way.
- The reference rule: the walk records the JSON Pointer of each examined subschema (the root is the empty string) and the names of the `$anchor` and `$dynamicAnchor` keywords of the examined subschemas. Each `$ref` and `$dynamicRef` must start with `#`. Its fragment must be the pointer of an examined subschema or the name of a recorded anchor. A pointer into `const`, `enum`, `default`, or an unknown keyword is refused.

## Audit entries

An audit entry is a CloudEvent with the data model `AuditEntryData` of `lib/audit.tsp`.

- A service writes the entry in the same database transaction as the change. The audit outbox of `constellation-platform-go` does this.
- The relay adds the entry to the Valkey stream `audit.stream:<app>`. Each stream entry has one field `event` with the CloudEvent in JSON. Only the audit service reads audit streams. A service writes only to its own audit stream.
- `source` is `/<app>`. `type` is `<app>.audit.recorded`. The type is not in the event catalog.
- `id` is a UUID in lowercase text form. UUIDv7 is recommended. The audit service removes duplicates by `source` and `id`. The schema of the shared `CloudEvent` does not express the UUID rule. The writer and the audit intake check it.
- `action` has the `PermissionKey` form and starts with `<app>:`. It does not have to be a key of the manifest.
- The audit service gets the app from the stream key `audit.stream:<app>`. The intake refuses an entry if `source` is not `/<app>`, if `type` is not `<app>.audit.recorded`, if `data.action` does not start with `<app>:`, if `id` is not a UUID, if only one of `act` and `acttype` is set, or if `ipAddress` is not a valid IPv4 or IPv6 address. The service of the stored entry is the app of the stream key.
- `result` is `success`, `denied`, `invalid`, or `failure`.
- `actor`, `actortype`, `act`, and `acttype` come from the verified principal of the request. `act` is the agent for an action of an agent for a user. It is the proposer for an action that a user approved.
- Limits: `summary` has 1 to 1024 characters. `details` has a maximum of 16 KiB in JSON. `requestId` has a maximum of 128 characters. `ipAddress` has a maximum of 45 characters and is a valid IPv4 or IPv6 address with no port and no zone. `userAgent` has a maximum of 512 characters. The full CloudEvent has a maximum of 64 KiB.
- `summary` and `details` contain no secret, no token, and no password.
- The first page of each search writes an audit entry with the action `audit:log:search`. Each export writes an entry with the action `audit:log:export`.
- An export has a count limit and a byte limit that the operator sets. The service streams the body. An export above a limit stops. Each principal can run 1 export at the same time.
- A reader ignores an unknown member of `data` and of the envelope. It does not refuse the entry for this reason. Then a new optional field is a MINOR change.
- The audit service API (`GET /v1/audit-entries`, `GET /v1/audit-entries/{id}`, `GET /v1/audit-entries/export`) needs the permission `audit:log:read`. Its responses have `Cache-Control: no-store` and `Pragma: no-cache`.

## Link templates

An application gives a `LinkTemplateSet`. A client builds a link from `baseUrl` and a template.

- `baseUrl` is `https://` and a host, or `http://localhost` for development. It can have a port. It can have a path prefix, for example `https://example.com/helpdesk`. A path segment is not `.` or `..`. It has no `/` at the end, no user info, no query, and no fragment.
- A `template` starts with `{base_url}/`. It is an RFC 6570 level 1 path template. It has no `..`, no `@`, no `?`, no `#`, and no reserved expansion such as `{+id}`.
- A consumer MUST percent-encode each variable value before it puts the value in the template.
- A consumer MUST compare the host of the final URL with the host of `baseUrl`. If the hosts are not equal, the consumer MUST NOT use the link.

## Outgoing webhooks

The events service sends events to external receivers. An admin registers a webhook endpoint with the operations of `/v1/webhook-endpoints`. The pager and later receivers use the same rules.

The pager sends alert changes to receivers with notification channels (`/v1/notification-channels`). A webhook channel has the format `slack`, `teams`, `discord`, or `generic`. Only the `generic` format has a signing secret and the Standard Webhooks headers. The pager uses the URL rules and the address rules of this section. Each operation of `/v1/notification-channels` needs a token with the single audience `pager`. A 403 writes an audit entry with the result `denied`, and a 422 writes one with the result `invalid`, as in "Operations" below. No log record, span attribute, metric label, or error body of a channel operation or of the background send has a webhook URL, an address, or a secret. This includes the attributes `url.full` and `http.url`, and the URL in an error message of the HTTP client. The automatic disable of a channel (410) writes an audit entry with the action `pager:notification_channel:disable` and the actor `system`.

A receiver URL with a token in its path, for example a Slack, Teams, or Discord URL, is a secret. The URL is write-only. Only the create and update requests have it. No response, audit entry, event, or notification log has the URL. A response has only the host (`urlHost`). The pager is an exception to the rule that a reader of the endpoint gets the full URL.

### Operations

- Each operation of `/v1/webhook-endpoints`, also the delivery and replay operations, needs a token with the single audience `events`. An array of audiences, even `["events"]`, gives 401. This stops the use of a token that was issued for more than one audience.
- Each operation that writes (create, update, delete, enable, disable, rotate the secret, and the 2 replays) writes an audit entry. A 403 writes an entry with the result `denied`. A 422 writes an entry with the result `invalid`.
- Each response of these operations, also an error response, has `Cache-Control: no-store` and `Pragma: no-cache`. The delivery log operations are included, because a delivery has the full event with its `data`.
- The routes have one wildcard for each path segment. A verb is a path segment (`/{id}/enable`), so the Go `net/http` router accepts the routes.

### Endpoint URL

- The URL is an absolute URL with the scheme `https`. The scheme `http` is valid only when the operator allows it. The URL has no user info and no fragment. It has a maximum of 2048 characters. A violation gives 422 `invalid_webhook_url`.
- The host is a DNS name or a canonical IP literal. The service refuses all other forms with 422 `invalid_webhook_url`. A canonical IPv4 literal has 4 decimal parts of 0 to 255, with no leading zero. A canonical IPv6 literal is in brackets and has no zone. The service refuses a decimal form (`2130706433`), a hexadecimal form (`0x7f000001`), an octal form (`0177.0.0.1`), a short form (`127.1`), and a host name with a last label that has only digits or starts with `0x`. The service lower-cases the host and removes one final dot before it checks the host.
- A URL with an IP literal in a refused range (see "Address rules"), or with the name `localhost` or a name under `.localhost`, gives 422 `webhook_url_refused`. The service accepts `localhost` and names under `.localhost` only when `127.0.0.1` is in the operator allow list.
- The URL can hold a token of the receiver. A holder of `events:webhook_endpoint:read` gets the full URL from get and list. An audit entry and an event have no URL. No log record, span attribute, metric label, or error body has the URL. This includes the attributes `url.full` and `http.url`, and the URL in an error message of the HTTP client.
- The service makes the secret when it creates the endpoint and when it rotates the secret. The secret has the form `whsec_` and the standard base64 of 32 random bytes. Only the create and rotate responses have it. The service shows it only once.
- The service stores the secret and the previous secret with envelope encryption. No log record, span attribute, metric label, audit entry, event, or error body has the secret or the previous secret. The `WebhookEndpoint` model of get and list never has a `secret`.

### CEL filter

- The filter has a maximum of 4096 bytes. The service uses the standard CEL macros and functions, with no extension library.
- The compile step has a parser recursion limit (default 32) and a result type of `bool` or `dyn`. A filter that does not compile gives 422 `invalid_filter`.
- The evaluation has a runtime cost limit (default 10000) and a time limit (default 100 milliseconds).
- An evaluation error is not a match. An error is a cost limit, the time limit, a missing key, or a result that is not a `bool`. The event is not sent to the endpoint. The service counts the error in a metric. It does not stop the other endpoints.
- A log record of an evaluation error has the endpoint ID and the revision only. It has no URL and no event data.

### Request

- The method is `POST`. The body is the CloudEvent in JSON, as it is on the stream. `Content-Type` is `application/cloudevents+json`.
- The request has 3 headers of the Standard Webhooks specification:
  - `webhook-id`: `msg_` and the UUID of the message. The value is the same for each attempt and each replay.
  - `webhook-timestamp`: the Unix time in seconds of the attempt.
  - `webhook-signature`: one or more signatures, separated by a space.
- A signature is `v1,` and the standard base64 of HMAC-SHA256. The key is the base64 decode of the part of the secret after `whsec_`. The signed text is `<webhook-id>.<webhook-timestamp>.<body>`.
- After a secret rotation, the header has the signatures of the new and the old secret during the grace time. The default is 24 hours. `previousSecretExpiresAt` gives the end.
- A receiver MUST compare signatures in constant time. A receiver MUST refuse a timestamp more than 5 minutes from its own clock. A receiver MUST delete duplicates by `webhook-id`.

### Delivery rules

- A 2xx status is a success.
- The outbound client has a connect time limit (default 5 seconds), a TLS handshake time limit (default 5 seconds), a response header time limit (default 10 seconds), and a total time limit (default 15 seconds). A time-out is a failure.
- The client reads a maximum of 64 KiB of the response body and discards it. It closes the connection if the body is longer.
- The connection uses TLS 1.2 or later. The client verifies the certificate chain and the host name with the system roots. A TLS error is a failure with the kind `tls`. No setting turns the verification off.
- A 410 status disables the endpoint with the reason `gone`.
- The service does not follow a redirect. A redirect counts as a failure.
- Other statuses, time-outs, and connection errors are retried with exponential backoff and jitter. The `Retry-After` header of a 429 or 503 response sets the wait, up to the maximum interval.
- A delivery older than the maximum age (default 24 hours) becomes `dead`.
- An endpoint with failures and no success for the disable time (default 72 hours) is disabled with the reason `failing`.
- The delivery log keeps a delivery for the retention period (default 7 days). It has no response body of the receiver.
- A replay sets a delivery to `pending` and starts a new age window. The replay keeps the `webhook-id`.

### Address rules

The check runs in the dialer, on the socket address of each connection, after DNS resolution and for each address that the dialer tries. The service does no second resolution after the check. The outbound client uses no HTTP proxy and ignores `HTTP_PROXY`, `HTTPS_PROXY`, and `NO_PROXY`. For each address, the service first removes the IPv6 zone. Then it unmaps an IPv4-mapped address (`::ffff:0:0/96`) and an address of the well-known NAT64 prefix (`64:ff9b::/96`) to the embedded IPv4 address. All checks, also the metadata check, use this result. There are 3 groups.

1. Always refused: unspecified (`0.0.0.0`, `::`), loopback (`127.0.0.0/8`, `::1`), link-local (`169.254.0.0/16`, `fe80::/10`), multicast (`224.0.0.0/4`, `ff00::/8`), broadcast `255.255.255.255`, `0.0.0.0/8`, `240.0.0.0/4`, the metadata addresses, IPv4-compatible `::/96` (but not `::1`, which is loopback), 6to4 `2002::/16`, Teredo `2001::/32`, NAT64 local-use `64:ff9b:1::/48`, site-local `fec0::/10`, the discard prefix `100::/64`, the deprecated 6to4 relay anycast `192.88.99.0/24`, and the deprecated ORCHID prefix `2001:10::/28`. The metadata addresses are `169.254.169.254` (AWS, Google Cloud, Azure, and others), `169.254.170.2` (Amazon ECS), `169.254.170.23` (Amazon EKS Pod Identity), `fd00:ec2::254` and `fd00:ec2::23` (AWS), `100.100.100.200` (Alibaba Cloud), `168.63.129.16` (Azure), and `192.0.0.192` (Oracle Cloud).
2. Refused unless the operator allows private targets: `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, carrier-grade NAT `100.64.0.0/10`, `fc00::/7`, `198.18.0.0/15`, `192.0.0.0/24`, and the documentation ranges `192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`, and `2001:db8::/32`.
3. The operator allow list accepts only loopback (`127.0.0.0/8` and `::1`), link-local (`169.254.0.0/16` and `fe80::/10`), and group 2 addresses. It never accepts a metadata address, also if the metadata address is in a group 2 range or in a link-local range. It cannot accept the other addresses of group 1. No setting allows a metadata address.

Group 1 stays refused also when private targets are allowed.

## Versions and compatible changes

- The release tag has the form `vMAJOR.MINOR.PATCH`. All files have the same version.
- MAJOR: a breaking change. Examples: remove or rename a field, an operation, or a union or enum value. Change the type of a field. Add a required request field. Make an optional request field required. Make a pattern or a limit stricter.
- MINOR: a compatible addition. Examples: a new service, a new operation, a new optional request field, a new response field.
- A new value of a response union is MINOR only if the doc text of the union tells a client to accept an unknown value. Otherwise it is MAJOR.
- A new value in event data is not MINOR. An event schema does not accept an extra value, so the new value needs a new registration file of the event type.
- PATCH: a change to doc comments only. The generated files change only in their descriptions.
- A change in `lib/` follows the same rules. It changes the files of all services.
- A service must work with the previous version. Thus an author does a breaking change in two steps. First, the author adds the new form as a compatible change (MINOR). In a later MAJOR release, the author removes the old form.
- The PR description of a contract change gives the type of change: MAJOR, MINOR, or PATCH. The `release-module` skill uses it to select the next version.
