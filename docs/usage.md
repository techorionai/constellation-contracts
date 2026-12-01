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
| `Constellation.Helpdesk.openapi.yaml`              | The helpdesk service: tickets and customers. The consumers are `constellation-platform-go` and `constellation-helpdesk`. In the OpenAPI file, each event data model is closed (`additionalProperties: false`) and the `subject` of each event model has a pattern `<resources>/<lowercase UUID>`.                                                                                                                                                                                                                                                                                                                                                                |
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

A consumer must not change the copy by hand. A change goes into this repository first.

Each service repository generates its own Go type for each shared model, for example `identity.Problem` and `audit.Problem`. oapi-codegen cannot share these types, because TypeSpec does not make external `$ref` values. `constellation-platform-go` can generate common Go types from `Constellation.Common.openapi.yaml` for code that is not specific to one service, for example the event relay.
