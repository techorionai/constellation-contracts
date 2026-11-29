import "@typespec/http";
import "@typespec/openapi";
import "../../lib";
import "./events";
import "./models";
import "./operations";

using Http;

/**
 * The events service API. Services register their event types with it.
 * Clients read the central event catalog through it.
 * Events do not go through this service. They go through the outbox and the Valkey streams.
 * The audience of the service is `events`. The register operation and each webhook operation need a token with the single audience `events`.
 * The webhook operations manage the endpoints of outgoing webhooks, the delivery log, and replays.
 * The event types of the service are in `services/events/events/event-types.json`.
 * The permission manifest of the service is in `services/events/manifest.json`.
 */
@service(#{ title: "Constellation Events" })
@useAuth(BearerAuth)
namespace Constellation.Events;
