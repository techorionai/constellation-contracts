import "@typespec/http";
import "@typespec/openapi";
import "../../lib";
import "./models";
import "./operations";
import "./events";

using Http;

/**
 * The pager service API. Services and Grafana send alerts. A person on duty lists, acknowledges, and resolves alerts. An admin manages the alert sources.
 * The audience of the service is `pager`.
 * The permission manifest of the service is in `services/pager/manifest.json`.
 * The event types of the service are in `services/pager/events/event-types.json`.
 */
@service(#{ title: "Constellation Pager" })
@useAuth(BearerAuth)
namespace Constellation.Pager;
