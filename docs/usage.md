# How to use this repository

This repository makes OpenAPI files only. It does not make Go code. Each consumer repository copies the OpenAPI file that it needs from a release tag, and generates its own code from the copy.

## Generated files

`npm run build` writes one OpenAPI 3.0.0 file for each `@service` namespace in `generated/openapi/`. It also writes one event type registration file for each service with typed event data in `generated/event-types/`.

| File                                               | Content                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| -------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Constellation.Common.openapi.yaml`                | The shared models only. It has no paths.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| `Constellation.<Service>.openapi.yaml`             | The routes of the service, and the shared models that the service uses.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| `services/<service>/manifest.json`                 | The permission manifest of a service, if the service has a fixed manifest. Examples: `services/identity/manifest.json` and `services/events/manifest.json`, and `services/audit/manifest.json`. A consumer copies it from the same tag as the OpenAPI file.                                                                                                                                                                                                                                                                                                                                                                                                      |
| `Constellation.Events.openapi.yaml`                | The events service: event type registration, the event catalog, webhook endpoints, and the delivery log. The events service also has the typed event types of `generated/event-types/events.event-types.json`. The consumers are `constellation-platform-go` and `constellation-events`. In the OpenAPI file, each event data model is closed (`additionalProperties: false`) and the `subject` of each event model has a pattern `<resources>/<lowercase UUID>`.                                                                                                                                                                                                |
| `Constellation.Audit.openapi.yaml`                 | The audit service: search, read, and export audit entries. The consumers are `constellation-platform-go` and `constellation-audit`. `constellation-platform-go` uses the shared audit model of `Constellation.Common.openapi.yaml`.                                                                                                                                                                                                                                                                                                                                                                                                                              |
| `Constellation.Email.openapi.yaml`                 | The email service: messages, templates, sender rules, suppressions, and the endpoint that receives provider notifications. The contract has no email provider field. The consumers are `constellation-platform-go` and `constellation-email`. The files `services/email/manifest.json` and `generated/event-types/email.event-types.json` come with it. In the OpenAPI file, each event data model is closed (`additionalProperties: false`) and the `subject` of each event model has a pattern `<resources>/<lowercase UUID>`.                                                                                                                                 |
| `Constellation.Helpdesk.openapi.yaml`              | The helpdesk service: tickets, customers, and teams. The consumers are `constellation-platform-go` and `constellation-helpdesk`. In the OpenAPI file, each event data model is closed (`additionalProperties: false`) and the `subject` of each event model has a pattern `<resources>/<lowercase UUID>`.                                                                                                                                                                                                                                                                                                                                                                |
| `Constellation.Pager.openapi.yaml`                 | The pager service: alerts with grouping, acknowledge, resolve, and activities, alert sources with intake tokens, notification channels for email and webhooks with a notification log, and the endpoint that receives Grafana webhooks. The consumers are `constellation-platform-go` and `constellation-pager`. The files `services/pager/manifest.json` and `generated/event-types/pager.event-types.json` come with it. In the OpenAPI file, each event data model is closed (`additionalProperties: false`) and the `subject` of each event model has a pattern `<resources>/<lowercase UUID>`.                                                                                                                                         |
| `Constellation.Identity.openapi.yaml`              | The identity service: the OAuth and OIDC endpoints, users, sessions, API tokens, and the introspection endpoint. The files `services/identity/manifest.json` and `generated/event-types/identity.event-types.json` come with it. A service that caches introspection results reads `identity.api_token.revoked` from `events.stream:identity` and removes the cached result of `data.tokenId`. A consumer checks `data` with the `dataSchema` of the registration file. The registration schema is closed and refuses extra fields. The `subject` must match `api-tokens/<tokenId>`. The consumers are `constellation-platform-go` and `constellation-identity`. |
| `generated/event-types/<service>.event-types.json` | The event type registration of a service with typed event data, with one `dataSchema` for each type. Example: `generated/event-types/helpdesk.event-types.json`. A consumer copies it from the same tag as the OpenAPI file, as it copies the manifest. The service embeds it and registers it with the events service.                                                                                                                                                                                                                                                                                                                                          |

Each service file is complete. A consumer needs only the file of its service. It does not need `Constellation.Common.openapi.yaml`.

All files have one version: the release tag of this repository. A change to one service makes a new tag for all services. Read the version rules in `docs/conventions.md`.

## For an author

An author is a person who changes a contract.

1. Add or change the `.tsp` files in `services/<service>/` or in `lib/`. For a new service, add the import to the root `main.tsp`. Follow `docs/conventions.md`.
2. Run `npm run format`, then `npm run build`. The build writes the files in `generated/openapi/`.
3. Run `npm run lint` and `npm test`.
4. Commit the `.tsp` files and the generated files in the same commit. Open a PR. CI fails if the generated files are not current. In the PR description, give the type of change: MAJOR, MINOR, or PATCH.
5. After the merge, the `release-module` skill makes a new tag `vX.Y.Z`.

## For a consumer

The role of each consumer:

| Consumer                                                 | Files that it copies                                                       | Code that it generates                                                                                                         |
| -------------------------------------------------------- | -------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `constellation-platform-go`                              | The file of each platform service, and `Constellation.Common.openapi.yaml` | The Go clients of all platform services, and the common Go types                                                               |
| A platform service, for example `constellation-identity` | The file of its own service, and its manifest file if it has one           | Its Go server stubs and types                                                                                                  |
| An application, for example `constellation-helpdesk`     | The file of its own API, when its API is in this repository                | Its Go server stubs. It does not generate a client for a platform service. It uses the clients of `constellation-platform-go`. |

Steps:

1. Select a release tag, for example `v0.1.0`. Do not use `main` or a branch name. The tag ruleset and immutable releases make sure that a tag does not change.
2. Get the file of the service with one of these two methods:
   - Raw URL at the tag:

     ```sh
     curl -fsSL -o api/openapi/Constellation.Identity.openapi.yaml \
       https://raw.githubusercontent.com/techorionai/constellation-contracts/v0.1.0/generated/openapi/Constellation.Identity.openapi.yaml
     ```

   - Manual copy: open the file at the tag on GitHub, and copy it into the consumer repository.
3. Commit the copy in the consumer repository, for example in `api/openapi/`. Also record the tag, for example in `api/openapi/CONTRACTS_VERSION`. Then a reviewer can see the version.
4. Generate the Go code from the copy, for example with oapi-codegen and `go generate`. The consumer repository owns the generator configuration.
5. To update, repeat steps 1 to 4 with the new tag. The `bump-dependency` skill does this.

## Inbound email

A consumer that reads inbound email uses the operations `InboundMessages_list`, `InboundMessages_get`, `InboundMessages_getRaw`, and `InboundMessages_getAttachment`.

- Read the message after the event `email.inbound.received`. The event has no address and no content. The `subject` of the event is `inbound-messages/<id>`.
- The caller needs the scope `email:inbound:read`. The role `inbound_reader` has it. The role `viewer` does not.
- The service deletes an inbound message 72 hours after `receivedAt` by default. Keep your own copy. Use `InboundMessages_getRaw` for the full message.
- Do not offer a download of an attachment or of the raw message if `verdicts.virus` is not `pass`. Only the verdict `fail` hides a message, so check the verdict.
- Do not use `InboundAttachment.contentType` as the content type of a response. The value is from an unknown sender.
- Each read of inbound content writes an audit entry with the action `email:inbound_message:read`.
- Sanitize `html` before you show it. It is content from an unknown sender.
- Do not trust `from` if `verdicts.dmarc` is not `pass`. Use `autoSubmitted` to filter auto replies.
- Set the response size limit of your client. An `InboundMessage` can be larger than 4 MiB.

### Message-ID of a sent message

- `Message.messageIdHeader` is the value of the `Message-ID` header that the provider sent. It is present after the provider accepted the message for one or more recipients, at the same time as `sentAt`. Before that, it is absent.
- A provider can replace the header that the service made. Use this value and do not make your own.
- Keep the value. An inbound reply has `In-Reply-To` and `references`. Match them with the kept value to find the message that the reply answers.
- The service deletes a message 24 hours after `sendAt`. Read and keep the value before this time.

## Helpdesk

- `Customers_list`, `Customers_get`, and `Customers_lookup` read customers. They need `helpdesk:customer:read`. `Customers_create` and `Customers_update` need `helpdesk:customer:write`.
- `Tickets_list` and `Tickets_get` read tickets. They need `helpdesk:ticket:read`. `Tickets_create` and `Tickets_update` need `helpdesk:ticket:write`.
- `SlaPolicies_list` lists the 4 SLA policies, one for each ticket priority. The order is `urgent`, `high`, `normal`, `low`. It needs `helpdesk:ticket:read`.
- `SlaPolicies_update` replaces the SLA policy of one priority. It needs `helpdesk:sla_policy:write`. The role `admin` has it. The roles `support_agent` and `viewer` do not. A target that is not in the body has no timer after the change. A change applies only to new tickets and to later priority changes.
- A ticket has the optional field `sla` with the timers `firstResponse` and `resolution`. The doc text of `TicketSla` gives the rules of the timers. The timers count calendar time. `Tickets_list` has the optional filter `slaBreached`.
- `authorType` and `actId` of a reply message tell the type of the principal that wrote the reply. A client must accept an unknown value of `authorType`.
- The events `helpdesk.sla.breached` and `helpdesk.sla_policy.updated` are new. The `subject` of a breach is `tickets/<ticketId>`. The `subject` of a policy change is `sla-policies/<priority>`.
- The audit action of a policy change is `helpdesk:sla_policy:update`. The audit target type is `sla_policy`. A permission and an audit action use the same resource, and the audit action has the verb of the change. For example, `helpdesk:sla_policy:write` permits `helpdesk:sla_policy:update`.
- `Teams_list` and `Teams_get` read teams. `TeamMembers_list` reads the members of a team. They need `helpdesk:ticket:read`. `Teams_create`, `Teams_update`, `Teams_delete`, `TeamMembers_add`, and `TeamMembers_remove` need `helpdesk:team:write`. The role `admin` has `helpdesk:team:write`. The roles `support_agent` and `viewer` do not.
- A team has a unique name (the service ignores case), an optional description, and a maximum of 200 members. A member is a principal of the type `user` or `agent`. `TeamMembers_add` is a `PUT` and is idempotent. `TeamMembers_list` returns all members in one response with no cursor. A principal has the same type in all teams. A client must accept an unknown value of `principalType` and `assigneeType`. The closed schema of the event data applies to the producer only. `Teams_list` gives the order `name` in lowercase, compared by Unicode code point, then `id`.
- `Teams_update` is a merge `PATCH`. A client cannot clear the description. To change it, send a new description of 1 to 500 characters.
- `Teams_delete` gives 409 `team_in_use` if a ticket with a status other than `closed` has the team. When the team is deleted, the assignment of each closed ticket of the team loses the team and the assignee. The service writes no event for these tickets. It does not change `assignedAt` or `updatedAt`, and it writes no audit entry for each ticket. `TeamMembers_remove` does not change the assignee of a ticket. The open tickets of the member keep their assignee.
- `Tickets_assign` (`PUT /v1/tickets/{ticketId}/assignment`) needs `helpdesk:ticket:write`. The body has the optional fields `teamId` and `assigneeId`. It replaces the full assignment. A field that is not present is cleared. The body `{}` clears the assignment. The response is the full ticket. `Tickets_update` does not change.
- `assigneeId` can be `me`. The value `me` is the `sub` of the token. For an agent that acts for a user, it is the user. The assignee must be a member of the team in `teamId`, or of one or more teams if `teamId` is not present. Else 422 `assignee_not_member`. A `sub` that is not a UUID is never a member. A `teamId` that does not exist gives 422 `team_unknown`. The membership check runs only when the request is not the same as the current assignment. To clear an assignee that left the team, send `{}`. To change it, send a different body.
- `Tickets_assign` checks in this order: the ticket exists (404 `ticket_not_found`), the status is not `closed` (409 `ticket_closed`), the request is not the same as the current assignment (200 with no change, no event, no audit entry), the team exists (422 `team_unknown`), and the member rule (422 `assignee_not_member`). To assign a closed ticket, open it again with `Tickets_update`.
- `Tickets_assign` does not change `updatedAt` and does not write `helpdesk.ticket.updated`. A client that looks for changed tickets with `updatedAt` must also use the event `helpdesk.ticket.assigned`. `assignedAt` changes only when the team or the assignee changes. A change of the status keeps the assignment.
- A ticket has the optional field `assignment` with `teamId`, `assigneeId`, `assigneeType`, and `assignedAt`. `Tickets_list` has the optional filters `teamId` and `assigneeId`. `assigneeId` can be `me`, `none` (tickets with no assignee), or a UUID. If the `sub` of the caller is not a UUID, `me` gives an empty page. The page token includes both filters.
- The event `helpdesk.ticket.assigned` has the `subject` `tickets/<ticketId>`. The data has IDs only: `ticketId`, `number`, `teamId`, `assigneeId`, `assigneeType`, `previousTeamId`, and `previousAssigneeId`. An empty assignment has no `teamId` and no `assigneeId`.
- The audit actions of teams are `helpdesk:team:create`, `helpdesk:team:update`, `helpdesk:team:delete`, `helpdesk:team:add_member`, and `helpdesk:team:remove_member` (target type `team`). The audit action of an assignment is `helpdesk:ticket:assign` (target type `ticket`).
- `TicketMessages_list` lists the messages of a ticket in the order `createdAt` ascending. It needs `helpdesk:ticket:read`.
- `TicketMessages_reply` sends a reply to the customer of a ticket. It needs `helpdesk:ticket:reply`. The role `support_agent` has it. The role `viewer` does not.
- The response of a reply is 202. The `deliveryStatus` is `pending`. Use `TicketMessages_list` to see the later status.
- A reply accepts the optional header `Idempotency-Key`. The scope of a key is the caller principal. The service keeps a key for 24 hours. Send the same key when you try a reply again after a time-out. Without a key, a second request makes a second reply and the customer gets two emails.
- A client must accept an unknown value of `kind`, `channel`, `deliveryStatus`, and `failureCode`.
- For the kind `customer_email`, the service always sends `senderVerified`. Show a warning unless the value is `true`.
- `TicketMessages_list` has a maximum `pageSize` of 50 and a default of 20, because each `text` can have 262144 characters. A client must set a limit on the size of a response, and must not load a whole page of large messages into memory at once.
- An inbound email with no text body, for example with only attachments, has the `text` value `(no text)`.
- A reply key is part of the request. The same key on another ticket gives 422 `idempotency_key_reused`.
- The events are `helpdesk.message.received` and `helpdesk.reply.created`. The `subject` of each is `tickets/<ticketId>`. The data has IDs only. It has no text and no address.
- The audit actions of the helpdesk are the permission keys: `helpdesk:ticket:create`, `helpdesk:ticket:update`, and `helpdesk:ticket:reply`. An inbound message writes `helpdesk:ticket:create` or `helpdesk:ticket:update` with `details.channel` `email`.
- `WebForm_createChallenge` and `WebForm_submit` are the public operations of the web form channel. They have no platform token and no scope. They have `x-public-operation: true`. The paths are `POST /v1/public/web-form/challenges` and `POST /v1/public/web-form/submissions`.
- A client gets a challenge in the ALTCHA format: `algorithm`, `challenge`, `maxnumber`, `salt`, and `signature`. The helpdesk sends `SHA-256` in this release. The client finds the integer `number` from 0 to `maxnumber` with `SHA-256(salt + number) = challenge`. A client must accept an unknown `algorithm`, and shows an error if it cannot compute it. The salt has the expiry time of the challenge.
- `WebForm_submit` has the body `WebFormSubmission`: `name`, `email`, `subject`, `text`, `proof`, and the optional hidden field `website`. `proof` is the base64 of the JSON object with `algorithm`, `challenge`, `number`, `salt`, and `signature`. The response is 202 with no body and no ticket number.
- The service does the checks of `WebForm_submit` in this order: web form on (404 `web_form_disabled`), body size of 64 KiB (413), rate limit for each client IP address (429), media type (415), schema (422 `validation_failed`), proof (422 `invalid_proof`), hidden field (202 with no ticket), and the limits for each email address and for all web tickets (429). A 429 has `Retry-After`.
- The email address of a web form request is not verified. A message of the kind `customer_web` has `senderVerified` `false`. Show a warning. A ticket of the web form has the channel `web`.
- A reply email to a `web` ticket does not copy the subject that the customer submitted. The service uses a fixed subject. The client shows a warning that the address is not verified.
- The rate limit of the public web form operations is for each client IP address. The client IP address is the connection peer address. The service uses a forwarded header only from proxies that the operator configures. The challenge limit is also for each client IP address.
- The minimum of `maxnumber` is 1000, for tests. A production deployment must use a much higher value.
- The event `helpdesk.message.received` has the channel `web` after the helpdesk registers the registration file of this release. A consumer must not refuse an event because of an unknown channel.
- A new web ticket writes the audit actions `helpdesk:customer:create` (only for a new customer) and `helpdesk:ticket:create` with the actor `system`. The details are `channel` `web` and `messageId`.
- CORS is not in the OpenAPI file. The service can answer a CORS preflight only for the origins that the operator allows, with no credentials.

A consumer must not change the copy by hand. A change goes into this repository first.

Each service repository generates its own Go type for each shared model, for example `identity.Problem` and `audit.Problem`. oapi-codegen cannot share these types, because TypeSpec does not make external `$ref` values. `constellation-platform-go` can generate common Go types from `Constellation.Common.openapi.yaml` for code that is not specific to one service, for example the event relay.
