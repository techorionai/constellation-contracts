import SwaggerParser from "@apidevtools/swagger-parser";
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { parse } from "yaml";
import { beforeAll, describe, expect, it } from "vitest";
import { checkSchema } from "../scripts/event-types.mjs";
import {
  compileEntry,
  loadCommon,
  root,
  schemaValidator,
  subjectPrefixes,
  type Doc,
} from "./helpers.js";

const pagerFile = join(root, "generated", "openapi", "Constellation.Pager.openapi.yaml");

const json = async (...parts: string[]): Promise<Doc> =>
  JSON.parse(await readFile(join(root, ...parts), "utf8"));

/** Operation ID, method, path, scope, and success status. */
const expected: [string, string, string, string, string][] = [
  ["Alerts_create", "post", "/v1/alerts", "pager:alert:create", "201"],
  ["Alerts_list", "get", "/v1/alerts", "pager:alert:read", "200"],
  ["Alerts_get", "get", "/v1/alerts/{id}", "pager:alert:read", "200"],
  ["Alerts_acknowledge", "post", "/v1/alerts/{id}/acknowledge", "pager:alert:manage", "200"],
  ["Alerts_resolve", "post", "/v1/alerts/{id}/resolve", "pager:alert:manage", "200"],
  ["AlertActivities_list", "get", "/v1/alerts/{id}/activities", "pager:alert:read", "200"],
  ["AlertSources_list", "get", "/v1/alert-sources", "pager:source:read", "200"],
  ["AlertSources_get", "get", "/v1/alert-sources/{id}", "pager:source:read", "200"],
  ["AlertSources_create", "post", "/v1/alert-sources", "pager:source:write", "201"],
  ["AlertSources_update", "patch", "/v1/alert-sources/{id}", "pager:source:write", "200"],
  ["AlertSources_delete", "delete", "/v1/alert-sources/{id}", "pager:source:write", "204"],
  [
    "AlertSources_rotateToken",
    "post",
    "/v1/alert-sources/{id}/rotate-token",
    "pager:source:write",
    "200",
  ],
  ["NotificationChannels_list", "get", "/v1/notification-channels", "pager:channel:read", "200"],
  ["NotificationChannels_get", "get", "/v1/notification-channels/{id}", "pager:channel:read", "200"],
  ["NotificationChannels_create", "post", "/v1/notification-channels", "pager:channel:write", "201"],
  ["NotificationChannels_update", "patch", "/v1/notification-channels/{id}", "pager:channel:write", "200"],
  ["NotificationChannels_delete", "delete", "/v1/notification-channels/{id}", "pager:channel:write", "204"],
  ["NotificationChannels_test", "post", "/v1/notification-channels/{id}/test", "pager:channel:write", "202"],
  [
    "NotificationChannels_rotateSecret",
    "post",
    "/v1/notification-channels/{id}/rotate-secret",
    "pager:channel:write",
    "200",
  ],
  [
    "NotificationChannels_listNotifications",
    "get",
    "/v1/notification-channels/{id}/notifications",
    "pager:channel:read",
    "200",
  ],
  ["Notifications_list", "get", "/v1/alerts/{id}/notifications", "pager:alert:read", "200"],
];

const intakeOp = "GrafanaIntake_receive";

/** Allowed query parameters of each operation. A path parameter is always `id`. */
const queryAllow: Record<string, string[]> = {
  Alerts_list: [
    "pageSize",
    "pageToken",
    "status",
    "severity",
    "originKind",
    "sourceId",
    "app",
    "from",
    "to",
  ],
  AlertActivities_list: ["pageSize", "pageToken"],
  AlertSources_list: ["pageSize", "pageToken"],
  NotificationChannels_list: ["pageSize", "pageToken"],
  NotificationChannels_listNotifications: ["pageSize", "pageToken"],
  Notifications_list: ["pageSize", "pageToken"],
};

const eventModels = [
  "PagerAlertTriggeredData",
  "PagerAlertAcknowledgedData",
  "PagerAlertResolvedData",
  "PagerNotificationFailedData",
  "PagerNotificationChannelDisabledData",
];

/** Request models that can have a `url` property. `AlertLink` has a link URL, not a webhook URL. The other names are the request models of channels. */
const urlAllowed = new Set([
  "AlertLink",
  "EmailChannelCreate",
  "WebhookChannelCreate",
  "NotificationChannelUpdate",
]);

interface Operation {
  id: string;
  method: string;
  path: string;
  op: Doc;
}

describe("pager service contract", () => {
  let doc: Doc;
  let ops: Operation[];
  let byId: Record<string, Operation>;
  let manifest: Doc;
  let registration: Doc;
  let check: (name: string) => (value: unknown) => boolean;
  let checkCommon: (name: string) => (value: unknown) => boolean;
  const resolveParam = (p: Doc): Doc =>
    p.$ref ? doc.components.parameters[p.$ref.split("/").pop()!] : p;

  beforeAll(async () => {
    doc = parse(await readFile(pagerFile, "utf8"));
    ops = [];
    for (const [path, item] of Object.entries<Doc>(doc.paths)) {
      for (const [method, op] of Object.entries<Doc>(item)) {
        ops.push({ id: op.operationId, method, path, op });
      }
    }
    byId = Object.fromEntries(ops.map((o) => [o.id, o]));
    manifest = await json("services", "pager", "manifest.json");
    registration = await json("generated", "event-types", "pager.event-types.json");
    check = schemaValidator(doc, "pager.openapi");
    checkCommon = schemaValidator(await loadCommon(), "common.openapi");
  });

  // U1
  it("U1: both emitters compile and write no file in the repository", async () => {
    const snapshot = async (folder: string) =>
      Object.fromEntries(
        await Promise.all(
          (await readdir(folder)).map(
            async (name) => [name, await readFile(join(folder, name), "utf8")] as const,
          ),
        ),
      );
    const folders = [join(root, "generated", "event-types"), join(root, "generated", "openapi")];
    const before = await Promise.all(folders.map(snapshot));
    const result = await compileEntry(join(root, "main.tsp"));
    expect(result.diagnostics).toEqual([]);
    expect(Object.keys(result.files)).toContain("Constellation.Pager.openapi.yaml");
    for (const model of eventModels) expect(result.schemaFiles, model).toContain(`${model}.json`);
    expect(await Promise.all(folders.map(snapshot))).toEqual(before);
    await SwaggerParser.validate(pagerFile);
  });

  // U2
  it("U2: operation IDs, methods, and paths", () => {
    expect(ops.map((o) => o.id).sort()).toEqual([...expected.map((e) => e[0]), intakeOp].sort());
    expect(ops.length).toBe(22);
    for (const [id, method, path, , success] of expected) {
      expect(byId[id].method, id).toBe(method);
      expect(byId[id].path, id).toBe(path);
      expect(byId[id].op.responses[success], id).toBeDefined();
    }
    expect(byId["Alerts_create"].op.responses["200"]).toBeDefined();
    expect(byId["Alerts_create"].op.responses["202"]).toBeUndefined();
    expect(byId[intakeOp].method).toBe("post");
    expect(byId[intakeOp].path).toBe("/v1/intake/grafana");
    expect(byId[intakeOp].op.responses["204"]).toBeDefined();
  });

  // U3
  it("U3: scopes of the operations are in the manifest, the intake has none", () => {
    const keys = new Set(manifest.permissions.map((p: Doc) => p.key));
    for (const [id, , , scope] of expected) {
      expect(byId[id].op["x-required-scopes"], id).toEqual([scope]);
      expect(keys.has(scope), scope).toBe(true);
    }
    expect(byId[intakeOp].op["x-required-scopes"]).toBeUndefined();
    expect(byId[intakeOp].op.security).toEqual([{}]);
    for (const o of ops) {
      if (o.id === intakeOp) continue;
      expect(o.op.security ?? doc.security, o.id).toEqual([{ BearerAuth: [] }]);
    }
  });

  // U4
  it("U4: no-store headers on each response of each operation, also errors", () => {
    for (const o of ops) {
      for (const [status, response] of Object.entries<Doc>(o.op.responses)) {
        const headers = response.headers ?? {};
        expect(headers["Cache-Control"]?.schema.enum, `${o.id} ${status}`).toEqual(["no-store"]);
        expect(headers["Pragma"]?.schema.enum, `${o.id} ${status}`).toEqual(["no-cache"]);
      }
    }
  });

  // U5
  it("U5: path and query parameters against an allow list", () => {
    for (const o of ops) {
      const params = (o.op.parameters ?? []).map(resolveParam);
      const names = params
        .filter((p: Doc) => p.in !== "header")
        .map((p: Doc) => `${p.in}:${p.name}`)
        .sort();
      const want = [
        ...(o.path.includes("{id}") ? ["path:id"] : []),
        ...(queryAllow[o.id] ?? []).map((q) => `query:${q}`),
      ].sort();
      expect(names, o.id).toEqual(want);
      expect(params.filter((p: Doc) => p.in === "header"), o.id).toEqual([]);
    }
  });

  // U6
  it("U6: the manifest", () => {
    expect(checkCommon("PermissionManifest")(manifest)).toBe(true);
    expect(manifest.app).toBe("pager");
    const keys: string[] = manifest.permissions.map((p: Doc) => p.key);
    expect(keys.sort()).toEqual([
      "pager:alert:create",
      "pager:alert:manage",
      "pager:alert:read",
      "pager:channel:read",
      "pager:channel:write",
      "pager:source:read",
      "pager:source:write",
    ]);
    const roles = Object.fromEntries(
      manifest.defaultRoles.map((r: Doc) => [r.key, [...r.permissions].sort()]),
    );
    expect(Object.keys(roles).sort()).toEqual(["admin", "reporter", "responder", "viewer"]);
    expect(roles.reporter).toEqual(["pager:alert:create"]);
    expect(roles.responder).toEqual(["pager:alert:manage", "pager:alert:read"]);
    expect(roles.viewer).toEqual(["pager:alert:read", "pager:channel:read", "pager:source:read"]);
    expect(roles.responder).not.toContain("pager:channel:read");
    expect(roles.reporter).not.toContain("pager:channel:read");
    expect(roles.admin).toEqual(keys);
  });

  // U7
  it("U7: intake request examples and limits", async () => {
    const validate = check("AlertIntake");
    const base = { action: "trigger", dedupKey: "k1", severity: "critical", summary: "Down" };
    const examples = await json("test", "examples", "pager-intake.json");
    expect(validate(examples.trigger)).toBe(true);
    expect(validate(examples.resolve)).toBe(true);
    const cases: [string, unknown][] = [
      ["dedupKey with a space", { ...base, dedupKey: "a b" }],
      ["summary of 501 characters", { ...base, summary: "s".repeat(501) }],
      ["resource.type Ticket", { ...base, resource: { app: "helpdesk", type: "Ticket", id: "1" } }],
      ["resource.app of 33 characters", { ...base, resource: { app: "a".repeat(33), type: "ticket", id: "1" } }],
      ["unknown action", { ...base, action: "page" }],
      ["unknown severity", { ...base, severity: "fatal" }],
      ["label value of 513 characters", { ...base, labels: { a: "v".repeat(513) } }],
      ["details of 4097 characters", { ...base, details: "d".repeat(4097) }],
    ];
    for (const [name, value] of cases) expect(validate(value), name).toBe(false);
    expect(validate({ ...base, summary: "s".repeat(500) })).toBe(true);
    expect(validate({ ...base, dedupKey: "d".repeat(255) })).toBe(true);
    expect(validate({ ...base, dedupKey: "d".repeat(256) })).toBe(false);
    // The OpenAPI 3.0 schema cannot limit a label key or the count of entries.
    // The doc comment gives the rules and the service gives 422 `validation_failed`.
    const labelDoc = doc.components.schemas.LabelValue.description as string;
    expect(labelDoc).toContain("^[A-Za-z_][A-Za-z0-9_.-]*$");
    expect(labelDoc).toContain("maximum of 32 entries");
    // R1: a link URL with a scheme other than http or https is not valid.
    const checkLink = check("AlertLink");
    expect(checkLink({ kind: "dashboard", url: "https://grafana.example.com/d/abc" })).toBe(true);
    for (const url of ["javascript:alert(1)", "data:text/html,x", "ftp://example.com/x"]) {
      expect(checkLink({ kind: "dashboard", url }), url).toBe(false);
    }
    expect(byId["Alerts_create"].op.description).toContain("413");
    expect(byId["Alerts_create"].op.description).toContain("app_claim_required");
    expect(byId["Alerts_create"].op.parameters ?? []).toEqual([]);
  });

  // R2, R3, R13
  it("R2, R3, R13: rotate grace period, Grafana alert count, token hint", () => {
    const rotate = check("AlertSourceRotate");
    expect(rotate({})).toBe(true);
    expect(rotate({ gracePeriodSeconds: 0 })).toBe(true);
    expect(rotate({ gracePeriodSeconds: 86400 })).toBe(true);
    expect(rotate({ gracePeriodSeconds: 86401 })).toBe(false);
    expect(rotate({ gracePeriodSeconds: -1 })).toBe(false);
    const rotateOp = byId["AlertSources_rotateToken"].op;
    expect(rotateOp.requestBody.required).not.toBe(true);
    expect(rotateOp.responses["422"]).toBeDefined();
    // The decode step must not refuse more than 100 alerts. Step 8 gives 422 `too_many_alerts`.
    expect(doc.components.schemas.GrafanaWebhookPayload.properties.alerts.maxItems).toBeUndefined();
    const hint = doc.components.schemas.AlertSource.properties.tokenHint;
    const re = new RegExp(hint.pattern);
    expect(re.test("aB_-")).toBe(true);
    expect(re.test("ab c")).toBe(false);
    expect(re.test("abcde")).toBe(false);
  });

  // U8
  it("U8: the registration file", () => {
    expect(registration.eventTypes.map((t: Doc) => t.type)).toEqual([
      "pager.alert.triggered",
      "pager.alert.acknowledged",
      "pager.alert.resolved",
      "pager.notification.failed",
      "pager.notification_channel.disabled",
    ]);
    expect(registration.source).toBe("/pager");
    expect(registration.app).toBe("pager");
    expect(checkCommon("EventTypeRegistration")(registration)).toBe(true);
    for (const entry of registration.eventTypes) {
      const text = JSON.stringify(entry.dataSchema);
      expect(entry.dataSchema.unevaluatedProperties, entry.type).toEqual({ not: {} });
      expect(checkSchema(entry.dataSchema), entry.type).toEqual([]);
      for (const word of ['"summary"', '"labels"', '"details"']) {
        expect(text, `${entry.type} ${word}`).not.toContain(word);
      }
    }
    const list = registration.eventTypes.map((t: Doc) => t.type);
    expect(list).toHaveLength(5);
  });

  // U9
  it("U9: a Grafana payload example, also with an unknown field", async () => {
    const validate = check("GrafanaWebhookPayload");
    const payload = await json("test", "examples", "pager-grafana.json");
    expect(payload.alerts.map((a: Doc) => a.status)).toEqual(["firing", "resolved"]);
    expect(validate(payload)).toBe(true);
    expect(validate({ ...payload, newField: { a: 1 } })).toBe(true);
    expect(validate({ ...payload, alerts: [{ ...payload.alerts[0], newField: 1 }] })).toBe(true);
    expect(doc.components.schemas.GrafanaWebhookPayload.additionalProperties).not.toBe(false);
    expect(doc.components.schemas.GrafanaAlert.additionalProperties).not.toBe(false);
    const { version, ...rest } = payload;
    expect(version).toBe("1");
    expect(validate(rest)).toBe(false);
  });

  // U10
  it("U10: the intake responses", () => {
    const op = byId[intakeOp].op;
    expect(Object.keys(op.responses).sort()).toEqual(
      ["204", "400", "401", "413", "415", "422", "429", "500", "503"].sort(),
    );
    expect(op.responses["403"]).toBeUndefined();
    expect(op.responses["401"].headers["WWW-Authenticate"]).toBeDefined();
    expect(op.responses["429"].headers["Retry-After"].required).toBe(true);
    expect(op.responses["503"].headers["Retry-After"].required ?? false).toBe(false);
    expect(Object.keys(op.requestBody.content)).toEqual(["application/json"]);
    for (const text of [
      "invalid_intake_token",
      "invalid_alert_payload",
      "unsupported_payload_version",
      "too_many_alerts",
      "in this order",
      "1 MiB",
      "actor `system`",
    ]) {
      expect(op.description, text).toContain(text);
    }
  });

  // U11 (issue 38 U14: the paths of the 2 new action operations)
  it("U11: action paths have the action as own segment", () => {
    for (const path of [
      "/v1/alerts/{id}/acknowledge",
      "/v1/alerts/{id}/resolve",
      "/v1/alert-sources/{id}/rotate-token",
    ]) {
      expect(doc.paths[path], path).toBeDefined();
    }
    for (const path of Object.keys(doc.paths)) {
      for (const segment of path.split("/")) {
        expect(segment, path).not.toMatch(/\{[^}]+\}[^/]|[^/]\{/);
        expect(segment, path).not.toContain(":");
      }
    }
  });

  // U12 (issue 38 U8: the 5 pager types, closed data, subjects)
  it("U12: event data examples and the named CloudEvent models", async () => {
    const examples = await json("test", "examples", "pager-events.json");
    const list = await json("services", "pager", "events", "event-types.json");
    expect(list.map((item: Doc) => item.data)).toEqual(eventModels);
    for (const item of list) {
      const entry = registration.eventTypes.find((t: Doc) => t.type === item.type);
      expect(entry, item.type).toBeDefined();
      const event = item.data.replace("Data", "Event");
      expect(doc.components.schemas[event].properties.data.allOf, event).toEqual([
        { $ref: `#/components/schemas/${item.data}` },
      ]);
      const re = new RegExp(doc.components.schemas[event].properties.subject.pattern);
      const prefix = subjectPrefixes[item.data];
      expect(re.test(`${prefix}/0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88`), event).toBe(true);
      expect(re.test(`${prefix}/ABC`), event).toBe(false);
      expect(examples[item.data].valid.length, item.data).toBeGreaterThan(0);
      const checkData = check(item.data);
      for (const value of examples[item.data].valid) expect(checkData(value), item.data).toBe(true);
      for (const { rule, value } of examples[item.data].invalid) {
        expect(checkData(value), `${item.data}: ${rule}`).toBe(false);
      }
    }
  });

  // U13 (issue 38 U13 is the test U5 of the group "notification channels")
  // U13
  // The conventions section "Intake webhooks" has `tsp example` blocks. test/docs.test.ts compiles them.
  it("U13: the conventions have the section Intake webhooks", async () => {
    const text = await readFile(join(root, "docs", "conventions.md"), "utf8");
    expect(text).toContain("## Intake webhooks");
    expect(text).toContain("invalid_intake_token");
  });

  // U14 (issue 38 U12: 429 on each of the 22 operations)
  it("U14: 429 with a required Retry-After on each operation", () => {
    for (const o of ops) {
      const r429 = o.op.responses["429"];
      expect(r429, o.id).toBeDefined();
      expect(r429.headers["Retry-After"].required, o.id).toBe(true);
    }
  });

  // U15
  it("U15: alert source examples", () => {
    const create = check("AlertSourceCreate");
    const base = { name: "grafana-main", kind: "grafana" };
    expect(create({ ...base, description: "d".repeat(1024) })).toBe(true);
    expect(create({ ...base, description: "d".repeat(1025) })).toBe(false);
    expect(create({ ...base, description: "a\nb" })).toBe(false);
    expect(create({ ...base, name: "Grafana" })).toBe(false);
    expect(create({ ...base, kind: "alertmanager" })).toBe(false);
    const token = "pgi_" + "A".repeat(43);
    const source = {
      id: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      name: "grafana-main",
      kind: "grafana",
      defaultSeverity: "critical",
      tokenHint: "AAAA",
      createdAt: "2026-11-30T10:00:00Z",
      updatedAt: "2026-11-30T10:00:00Z",
    };
    const withToken = check("AlertSourceWithToken");
    expect(withToken({ source, token })).toBe(true);
    expect(withToken({ source, token: "pgi_short" })).toBe(false);
  });

  // Issue 38: U4, U5, U6, U10, U11
  describe("notification channels", () => {
    const at = "2026-12-01T10:00:00Z";
    const channels = () => json("test", "examples", "pager-channels.json");

    it("U5: no response has a webhook URL, and the secret is in one model only", async () => {
      const schemas: Record<string, Doc> = doc.components.schemas;
      for (const [name, schema] of Object.entries(schemas)) {
        const props = Object.keys(schema.properties ?? {});
        if (!urlAllowed.has(name)) expect(props, name).not.toContain("url");
        if (name !== "NotificationChannelWithSecret") {
          expect(props, name).not.toContain("signingSecret");
        }
      }
      expect(Object.keys(schemas.NotificationChannel.properties)).toContain("urlHost");
      const examples = await channels();
      expect(JSON.stringify(examples.responses)).not.toMatch(/https?:\/\//);
    });

    it("U6: channel create examples", async () => {
      const examples = await channels();
      const create = check("NotificationChannelCreate");
      expect(create(examples.create.email)).toBe(true);
      expect(create(examples.create.webhook)).toBe(true);
      expect(create(examples.create.webhookHttp)).toBe(true);
      expect(examples.create.webhookHttp.url).toMatch(/^http:\/\//);
      const email = examples.create.email;
      const webhook = examples.create.webhook;
      const pad = (n: number) => "https://h.example/" + "a".repeat(n - 18);
      expect(create({ ...email, url: webhook.url }), "addresses and url").toBe(false);
      expect(create({ ...webhook, url: pad(2049) }), "2049 characters").toBe(false);
      expect(create({ ...webhook, url: pad(2048) }), "2048 characters").toBe(true);
      const many = (n: number) => Array.from({ length: n }, (_, i) => `a${i}@example.com`);
      expect(create({ ...email, addresses: many(21) }), "21 addresses").toBe(false);
      expect(create({ ...email, addresses: many(20) }), "20 addresses").toBe(true);
      expect(create({ ...email, addresses: [] }), "no address").toBe(false);
      expect(create({ ...email, name: "Ops" }), "name").toBe(false);
      expect(create({ ...webhook, format: "pagerduty" }), "format").toBe(false);
      expect(create({ ...email, notifyOn: ["triggered", "triggered"] }), "duplicate").toBe(false);
    });

    it("U10: notification activities", async () => {
      const examples = await channels();
      const activity = check("AlertActivity");
      expect(activity(examples.activity.failed)).toBe(true);
      expect(examples.activity.failed.actor).toBeUndefined();
      expect(examples.activity.failed.occurrenceCount).toBeGreaterThan(0);
      expect(activity(examples.activity.sent)).toBe(true);
      const text = doc.components.schemas.AlertActivity.description as string;
      expect(text).toContain("no `actor`");
      expect(text).toContain("occurrenceCount");
      expect(doc.components.schemas.AlertActivityKind.enum).toEqual([
        "triggered",
        "acknowledged",
        "resolved",
        "notification_sent",
        "notification_failed",
      ]);
    });

    it("U11: the generic body, the update model, and the response models", async () => {
      const examples = await channels();
      const body = check("PagerWebhookAlertBody");
      expect(body(examples.body.triggered)).toBe(true);
      expect(body(examples.body.test)).toBe(true);
      expect(examples.body.test.alert).toBeUndefined();
      expect(body({ type: "other", sentAt: at })).toBe(false);
      const update = check("NotificationChannelUpdate");
      expect(update({ enabled: true })).toBe(true);
      expect(update({ addresses: ["a@example.com"] })).toBe(true);
      expect(update({ url: "https://h.example/x" })).toBe(true);
      expect(update({ kind: "email" }), "kind").toBe(false);
      expect(update({ format: "slack" }), "format").toBe(false);
      const notification = check("Notification");
      expect(notification(examples.responses.notification)).toBe(true);
      expect(notification(examples.responses.testNotification)).toBe(true);
      expect(examples.responses.testNotification.alertId).toBeUndefined();
      expect(notification({ ...examples.responses.notification, status: "queued" })).toBe(false);
      const withSecret = check("NotificationChannelWithSecret");
      expect(withSecret(examples.responses.withSecret)).toBe(true);
      const channel = examples.responses.withSecret.channel;
      expect(withSecret({ channel, signingSecret: "whsec_x" })).toBe(false);
      expect(check("NotificationChannel")(channel)).toBe(true);
    });

    it("U4: operation texts name the error codes and the audit actions", () => {
      const text = (name: string) => byId[name].op.description as string;
      expect(text("NotificationChannels_create")).toContain("invalid_webhook_url");
      expect(text("NotificationChannels_create")).toContain("webhook_url_refused");
      expect(text("NotificationChannels_create")).toContain("notification_channel_name_taken");
      expect(text("NotificationChannels_update")).toContain("empty_update");
      expect(text("NotificationChannels_update")).toContain("`gone`");
      expect(text("NotificationChannels_test")).toContain("notification_channel_disabled");
      expect(text("NotificationChannels_rotateSecret")).toContain("no_signing_secret");
      const all = Object.values(byId)
        .map((o) => o.op.description as string)
        .join("\n");
      for (const action of ["create", "update", "delete", "test", "rotate_secret", "disable"]) {
        expect(all, action).toContain(`pager:notification_channel:${action}`);
      }
      expect(all).toContain("the actor `system`");
      const events = doc.components.schemas;
      expect(events.PagerNotificationFailedData.additionalProperties).toBe(false);
      expect(events.PagerNotificationChannelDisabledData.additionalProperties).toBe(false);
    });
    // Issue 38 U9: the section "Outgoing webhooks" has the pager rules. It has no new `tsp example` block. test/docs.test.ts compiles the blocks of the old text.
    it("U9: the conventions name the pager channel rules, with no new tsp example block", async () => {
      const text = await readFile(join(root, "docs", "conventions.md"), "utf8");
      const start = text.indexOf("## Outgoing webhooks");
      const end = text.indexOf("### Endpoint URL", start);
      const section = text.slice(start, end);
      expect(section).toContain("/v1/notification-channels");
      expect(section).toContain("single audience `pager`");
      expect(section).toContain("`denied`");
      expect(section).toContain("`invalid`");
      expect(section).toContain("`url.full`");
      expect(section).toContain("`pager:notification_channel:disable`");
      expect(section).not.toContain("```tsp example");
    });

    it("the interface text has the log, audience, and audit rules", async () => {
      const source = await readFile(
        join(root, "services", "pager", "operations", "channels.tsp"),
        "utf8",
      );
      const head = source.slice(0, source.indexOf("interface NotificationChannels"));
      for (const text of [
        "single audience `pager`",
        "the result `denied`",
        "the result `invalid`",
        "`url.full`",
        "`http.url`",
        "error message of the HTTP client",
      ]) {
        expect(head, text).toContain(text);
      }
    });
  });
});
