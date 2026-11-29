import Ajv2020 from "ajv/dist/2020.js";
import { readFile } from "node:fs/promises";
import { join } from "node:path";
import { parse } from "yaml";
import { beforeAll, describe, expect, it } from "vitest";
import {
  loadCommon,
  resolveRef,
  root,
  schemaValidator,
  type Doc,
} from "./helpers.js";

const eventsFile = join(
  root,
  "generated",
  "openapi",
  "Constellation.Events.openapi.yaml",
);

async function json(...parts: string[]): Promise<any> {
  return JSON.parse(await readFile(join(root, ...parts), "utf8"));
}

const endpointOps = [
  "WebhookEndpoints_create",
  "WebhookEndpoints_list",
  "WebhookEndpoints_get",
  "WebhookEndpoints_update",
  "WebhookEndpoints_delete",
  "WebhookEndpoints_enable",
  "WebhookEndpoints_disable",
  "WebhookEndpoints_rotateSecret",
];

const eventModels = [
  "WebhookEndpointCreatedData",
  "WebhookEndpointUpdatedData",
  "WebhookEndpointDeletedData",
  "WebhookEndpointEnabledData",
  "WebhookEndpointDisabledData",
  "WebhookEndpointSecretRotatedData",
];

describe("events service webhook operations", () => {
  let doc: Doc;
  let byId: Record<string, Doc>;
  let manifest: Doc;
  let registration: Doc;
  let check: (name: string) => (value: unknown) => boolean;
  let checkCommon: (name: string) => (value: unknown) => boolean;

  const params = (id: string): Doc[] =>
    (byId[id].parameters as Doc[]).map((p) => resolveRef(doc, p));

  beforeAll(async () => {
    doc = parse(await readFile(eventsFile, "utf8"));
    byId = {};
    for (const item of Object.values<Doc>(doc.paths)) {
      for (const op of Object.values<Doc>(item)) byId[op.operationId] = op;
    }
    manifest = await json("services", "events", "manifest.json");
    registration = await json(
      "generated",
      "event-types",
      "events.event-types.json",
    );
    check = schemaValidator(doc, "events.openapi");
    checkCommon = schemaValidator(await loadCommon(), "common.openapi");
  });

  // U2
  it("U2: WebhookEndpoint examples and limits", async () => {
    const validate = check("WebhookEndpoint");
    const { valid, invalid } = await json("test", "examples", "webhook-endpoint.json");
    expect(valid.length).toBeGreaterThan(0);
    for (const value of valid) expect(validate(value)).toBe(true);
    invalid.forEach((value: unknown, index: number) => {
      expect(validate(value), `invalid example ${index}`).toBe(false);
    });
  });

  // U3
  it("U3: the secret pattern", () => {
    const validate = check("WebhookEndpointWithSecret");
    const base = {
      id: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      url: "https://hooks.example.com/x",
      eventTypes: ["helpdesk.ticket.created"],
      enabled: true,
      revision: 1,
      createdAt: "2026-01-02T03:04:05Z",
      updatedAt: "2026-01-02T03:04:05Z",
    };
    const body = "A".repeat(43) + "=";
    expect(validate({ ...base, secret: `whsec_${body}` })).toBe(true);
    expect(validate({ ...base, secret: `whsec_${"a+/".repeat(14)}a=` })).toBe(true);
    expect(validate({ ...base, secret: body })).toBe(false);
    expect(validate({ ...base, secret: `whsec_${"a-_".repeat(14)}a=` })).toBe(false);
    expect(validate({ ...base, secret: `whsec_${"A".repeat(43)}` })).toBe(false);
    expect(validate(base)).toBe(false);
    // R23: a read response must not have a secret.
    expect(check("WebhookEndpoint")(base)).toBe(true);
    expect(check("WebhookEndpoint")({ ...base, secret: `whsec_${body}` })).toBe(false);
    expect(doc.components.schemas.WebhookSecret.pattern).toBe("^whsec_[A-Za-z0-9+/]{43}=$");
  });

  // U4
  it("U4: WebhookDeliveryDetail examples, attempts, and no response body", async () => {
    const validate = check("WebhookDeliveryDetail");
    const { valid, invalid } = await json("test", "examples", "webhook-delivery.json");
    for (const value of valid) expect(validate(value)).toBe(true);
    invalid.forEach((value: unknown, index: number) => {
      expect(validate(value), `invalid example ${index}`).toBe(false);
    });
    const names: string[] = [];
    for (const name of ["WebhookDelivery", "WebhookDeliveryDetail", "WebhookAttempt"]) {
      names.push(...Object.keys(doc.components.schemas[name].properties));
    }
    for (const name of names) {
      expect(name.toLowerCase(), name).not.toContain("body");
      expect(name.toLowerCase(), name).not.toContain("response");
    }
    for (const id of ["WebhookDeliveries_get", "WebhookDeliveries_list"]) {
      expect(byId[id].description, id).toContain("response body of the receiver");
    }
  });

  // U5
  it("U5: the webhook operations have the no-store headers in each response", () => {
    const ids = Object.keys(byId).filter((id) => id.startsWith("Webhook"));
    expect(ids.length).toBe(endpointOps.length + 4);
    for (const id of ids) {
      for (const [status, response] of Object.entries<Doc>(byId[id].responses)) {
        const headers = response.headers ?? {};
        expect(headers["Cache-Control"]?.schema?.enum, `${id} ${status}`).toEqual(["no-store"]);
        expect(headers.Pragma?.schema?.enum, `${id} ${status}`).toEqual(["no-cache"]);
      }
    }
  });

  // U6
  it("U6: scopes and the shared error responses of the new operations", () => {
    const scopes: Record<string, string> = {
      WebhookEndpoints_create: "events:webhook_endpoint:write",
      WebhookEndpoints_list: "events:webhook_endpoint:read",
      WebhookEndpoints_get: "events:webhook_endpoint:read",
      WebhookEndpoints_update: "events:webhook_endpoint:write",
      WebhookEndpoints_delete: "events:webhook_endpoint:write",
      WebhookEndpoints_enable: "events:webhook_endpoint:write",
      WebhookEndpoints_disable: "events:webhook_endpoint:write",
      WebhookEndpoints_rotateSecret: "events:webhook_endpoint:write",
      WebhookDeliveries_list: "events:webhook_delivery:read",
      WebhookDeliveries_get: "events:webhook_delivery:read",
      WebhookDeliveries_replay: "events:webhook_delivery:replay",
      WebhookDeliveries_replayRange: "events:webhook_delivery:replay",
    };
    for (const [id, scope] of Object.entries(scopes)) {
      expect(byId[id]["x-required-scopes"], id).toEqual([scope]);
      for (const status of ["401", "403", "429", "503"]) {
        expect(byId[id].responses[status], `${id} ${status}`).toBeDefined();
      }
      const retry = byId[id].responses["503"].headers["Retry-After"];
      expect(retry.required ?? false, id).toBe(false);
    }
  });

  // U7
  it("U7: parameters of WebhookDeliveries_list", () => {
    const list = params("WebhookDeliveries_list");
    const names = list.map((p) => p.name);
    for (const name of ["pageToken", "pageSize", "status", "from", "to"]) {
      expect(names).toContain(name);
    }
    expect(names).not.toContain("createdFrom");
    expect(byId["WebhookDeliveries_list"].description).toContain(
      "A `from` that is not before `to` gives 400 `invalid_parameter`",
    );
    const size = list.find((p) => p.name === "pageSize");
    expect(size.schema.minimum).toBe(1);
    expect(size.schema.maximum).toBe(200);
  });

  // U8
  it("U8: the generated registration file", async () => {
    expect(registration.eventTypes.map((t: Doc) => t.type)).toEqual([
      "events.webhook_endpoint.created",
      "events.webhook_endpoint.updated",
      "events.webhook_endpoint.deleted",
      "events.webhook_endpoint.enabled",
      "events.webhook_endpoint.disabled",
      "events.webhook_endpoint.secret_rotated",
    ]);
    expect(registration.app).toBe("events");
    expect(registration.source).toBe("/events");
    expect(checkCommon("EventTypeRegistration")(registration)).toBe(true);
    const list = await json("services", "events", "events", "event-types.json");
    expect(list.map((item: Doc) => item.data)).toEqual(eventModels);
    const examples = await json("test", "examples", "events-events.json");
    for (const item of list) {
      const entry = registration.eventTypes.find((t: Doc) => t.type === item.type);
      const text = JSON.stringify(entry.dataSchema);
      expect(text, item.type).not.toContain('"$id"');
      expect(Buffer.byteLength(text)).toBeLessThan(64 * 1024);
      const event = item.data.replace("Data", "Event");
      expect(doc.components.schemas[event].properties.data.allOf, event).toEqual([
        { $ref: `#/components/schemas/${item.data}` },
      ]);
      // U9
      const validate = new Ajv2020({ strict: true, validateFormats: false }).compile(
        entry.dataSchema,
      );
      const { valid, invalid } = examples[item.data];
      expect(valid.length, item.data).toBeGreaterThan(0);
      for (const value of valid) expect(validate(value), item.data).toBe(true);
      for (const { rule, value } of invalid) {
        expect(validate(value), `${item.data}: ${rule}`).toBe(false);
      }
      for (const word of ["url", "description", "secret"]) {
        expect(Object.keys(entry.dataSchema.properties), `${item.type} ${word}`).not.toContain(word);
      }
      expect(validate({ ...valid[0], extra: 1 }), `${item.type} extra`).toBe(false);
    }
  });

  // U10
  it("U10: the manifest has the new keys and the role webhook_admin", () => {
    expect(checkCommon("PermissionManifest")(manifest)).toBe(true);
    const keys = manifest.permissions.map((p: Doc) => p.key);
    for (const key of [
      "events:webhook_endpoint:read",
      "events:webhook_endpoint:write",
      "events:webhook_delivery:read",
      "events:webhook_delivery:replay",
    ]) {
      expect(keys).toContain(key);
    }
    const role = (key: string) => manifest.defaultRoles.find((r: Doc) => r.key === key);
    expect([...role("webhook_admin").permissions].sort()).toEqual([
      "events:catalog:read",
      "events:webhook_delivery:read",
      "events:webhook_delivery:replay",
      "events:webhook_endpoint:read",
      "events:webhook_endpoint:write",
    ]);
    expect(role("producer").permissions).toEqual([
      "events:event_type:register",
      "events:catalog:read",
    ]);
    expect(role("reader").permissions).toEqual(["events:catalog:read"]);
  });

  // U12
  it("U12: declared error responses", () => {
    for (const id of ["WebhookEndpoints_create", "WebhookEndpoints_update", "WebhookDeliveries_replayRange"]) {
      expect(byId[id].responses["422"], id).toBeDefined();
    }
    for (const [id, op] of Object.entries<Doc>(byId)) {
      if (!id.startsWith("Webhook") || id === "WebhookEndpoints_create") continue;
      if (id === "WebhookEndpoints_list") continue;
      expect(op.responses["404"], id).toBeDefined();
    }
    for (const id of ["WebhookDeliveries_replay", "WebhookDeliveries_replayRange"]) {
      expect(byId[id].responses["409"], id).toBeDefined();
    }
    expect(byId["WebhookDeliveries_list"].responses["400"]).toBeDefined();
    const codes = Object.values(byId)
      .map((op) => op.description ?? "")
      .join("\n");
    for (const code of [
      "invalid_webhook_url",
      "webhook_url_refused",
      "unknown_event_type",
      "invalid_filter",
      "limit_exceeded",
      "webhook_endpoint_not_found",
      "webhook_delivery_not_found",
      "webhook_endpoint_disabled",
      "webhook_delivery_in_progress",
      "replay_range_too_large",
      "invalid_parameter",
    ]) {
      expect(codes, code).toContain(code);
    }
    for (const action of [
      "events:webhook_endpoint:create",
      "events:webhook_endpoint:update",
      "events:webhook_endpoint:delete",
      "events:webhook_endpoint:enable",
      "events:webhook_endpoint:disable",
      "events:webhook_endpoint:rotate_secret",
      "events:webhook_delivery:replay",
    ]) {
      expect(codes, action).toContain(action);
    }
  });

  // U13
  it("U13: WebhookEndpointUpdate", () => {
    const schema = doc.components.schemas.WebhookEndpointUpdate;
    expect(schema.required ?? []).toEqual([]);
    expect(schema.properties.description.nullable).toBe(true);
    expect(schema.properties.filter.nullable).toBe(true);
    const validate = check("WebhookEndpointUpdate");
    expect(validate({})).toBe(true);
    expect(validate({ description: null, filter: null })).toBe(true);
    expect(validate({ url: null })).toBe(false);
    expect(validate({ eventTypes: [] })).toBe(false);
  });

  // U14
  it("U14: the body of WebhookDeliveries_replayRange", () => {
    const schema = doc.components.schemas.WebhookReplayRange;
    expect(schema.required.sort()).toEqual(["from", "to"]);
    expect(schema.properties.statuses.default).toEqual(["dead"]);
    const validate = check("WebhookReplayRange");
    const range = { from: "2026-01-01T00:00:00Z", to: "2026-01-02T00:00:00Z" };
    expect(validate(range)).toBe(true);
    expect(validate({ ...range, statuses: ["dead", "succeeded"] })).toBe(true);
    expect(validate({ ...range, statuses: ["pending"] })).toBe(false);
    expect(validate({ ...range, statuses: ["dead", "dead"] })).toBe(false);
    expect(validate({ from: range.from })).toBe(false);
    const text: string = byId["WebhookDeliveries_replayRange"].description;
    for (const rule of [
      "`from` is inclusive and `to` is exclusive",
      "422 `validation_failed` with the pointer `/from`",
      "A disabled endpoint gives 409 `webhook_endpoint_disabled` and changes nothing",
      "10000",
    ]) {
      expect(text, rule).toContain(rule);
    }
  });

  // U15
  it("U15: parameters of WebhookEndpoints_list", () => {
    const list = params("WebhookEndpoints_list");
    expect(list.map((p) => p.name).sort()).toEqual(["pageSize", "pageToken"]);
    const size = list.find((p) => p.name === "pageSize");
    expect(size.schema.minimum).toBe(1);
    expect(size.schema.maximum).toBe(200);
  });

  // R4, R10, R12, R13 (checks of the review fixes)
  it("R10: no route has a parameter and a verb in one path segment", () => {
    for (const path of Object.keys(doc.paths)) {
      for (const segment of path.split("/")) {
        if (segment.includes("{")) expect(segment, path).toMatch(/^{[A-Za-z]+}$/);
      }
    }
  });

  it("R12: limits of the delivery models", () => {
    const delivery = doc.components.schemas.WebhookDelivery.properties;
    expect(delivery.attemptCount.minimum).toBe(0);
    expect(delivery.lastStatusCode.minimum).toBe(100);
    expect(delivery.lastStatusCode.maximum).toBe(599);
    expect(doc.components.schemas.WebhookAttempt.properties.statusCode.maximum).toBe(599);
    const message = new RegExp(delivery.messageId.pattern);
    expect(message.test("msg_0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88")).toBe(true);
    expect(message.test("0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88")).toBe(false);
    expect(delivery.eventId.maxLength).toBe(128);
    expect(doc.components.schemas.WebhookReplayRange.properties.statuses.uniqueItems).toBe(true);
  });

  it("R13: the endpoint types and the event types agree", async () => {
    const schemas = doc.components.schemas;
    expect(schemas.ResourceId.pattern).toBe(schemas.EventResourceId.pattern);
    expect(schemas.ResourceId.format).toBe(schemas.EventResourceId.format);
    expect(schemas.WebhookDisabledReason.enum).toEqual(schemas.WebhookEndpointDisabledReason.enum);
  });

  // U11 (docs rules of the section "Outgoing webhooks")
  it("U11: the conventions give the delivery rules", async () => {
    const text = await readFile(join(root, "docs", "conventions.md"), "utf8");
    const start = text.indexOf("## Outgoing webhooks");
    expect(start).toBeGreaterThan(-1);
    const section = text.slice(start, text.indexOf("\n## ", start + 5));
    for (const word of [
      "webhook-id",
      "webhook-timestamp",
      "webhook-signature",
      "application/cloudevents+json",
      "HMAC-SHA256",
      "whsec_",
      "169.254.169.254",
      "64:ff9b::/96",
      "410",
      "redirect",
      "168.63.129.16",
      "192.0.0.192",
      "169.254.170.2",
      "169.254.170.23",
      "fd00:ec2::23",
      "envelope encryption",
      "url.full",
      "single audience",
      "parser recursion limit",
      "runtime cost limit",
      "evaluation error is not a match",
      "no HTTP proxy",
      "64 KiB",
      "TLS 1.2",
      "canonical IP literal",
    ]) {
      expect(section.toLowerCase(), word).toContain(word.toLowerCase());
    }
    // R3: test/docs.test.ts compiles each tsp example block of the file. This section has none.
    expect(section).not.toContain("```tsp example");
  });
});
