import SwaggerParser from "@apidevtools/swagger-parser";
import Ajv2020 from "ajv/dist/2020.js";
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
  type Doc,
} from "./helpers.js";

const emailFile = join(root, "generated", "openapi", "Constellation.Email.openapi.yaml");

const json = async (...parts: string[]): Promise<Doc> =>
  JSON.parse(await readFile(join(root, ...parts), "utf8"));

/** Operation ID, method, path, scope, and success status. */
const expected: [string, string, string, string, string][] = [
  ["Messages_send", "post", "/v1/messages", "email:message:send", "202"],
  ["Messages_get", "get", "/v1/messages/{id}", "email:message:read", "200"],
  ["Messages_list", "get", "/v1/messages", "email:message:read", "200"],
  ["Templates_list", "get", "/v1/templates", "email:template:read", "200"],
  ["Templates_get", "get", "/v1/templates/{id}", "email:template:read", "200"],
  ["Templates_create", "post", "/v1/templates", "email:template:write", "201"],
  ["Templates_update", "patch", "/v1/templates/{id}", "email:template:write", "200"],
  ["Templates_delete", "delete", "/v1/templates/{id}", "email:template:write", "204"],
  ["SenderRules_list", "get", "/v1/sender-rules", "email:sender:read", "200"],
  ["SenderRules_create", "post", "/v1/sender-rules", "email:sender:write", "201"],
  ["SenderRules_delete", "delete", "/v1/sender-rules/{id}", "email:sender:write", "204"],
  ["Suppressions_list", "get", "/v1/suppressions", "email:suppression:read", "200"],
  ["Suppressions_lookup", "post", "/v1/suppressions:lookup", "email:suppression:read", "200"],
  ["Suppressions_create", "post", "/v1/suppressions", "email:suppression:write", "201"],
  ["Suppressions_delete", "delete", "/v1/suppressions/{id}", "email:suppression:write", "204"],
  ["InboundMessages_list", "get", "/v1/inbound-messages", "email:inbound:read", "200"],
  ["InboundMessages_get", "get", "/v1/inbound-messages/{id}", "email:inbound:read", "200"],
  ["InboundMessages_getRaw", "get", "/v1/inbound-messages/{id}/raw", "email:inbound:read", "200"],
  [
    "InboundMessages_getAttachment",
    "get",
    "/v1/inbound-messages/{id}/attachments/{index}",
    "email:inbound:read",
    "200",
  ],
];

const providerOp = "ProviderNotifications_receive";

/** Allowed query parameters of each operation. A path parameter is always `id`. */
const queryAllow: Record<string, string[]> = {
  Messages_list: ["pageSize", "pageToken", "status", "createdFrom", "createdTo"],
  Templates_list: ["pageSize", "pageToken"],
  SenderRules_list: ["pageSize", "pageToken", "app"],
  Suppressions_list: ["pageSize", "pageToken", "reason"],
  InboundMessages_list: ["pageSize", "pageToken", "receivedFrom", "receivedTo"],
};

const eventModels = [
  "EmailMessageSentData",
  "EmailMessageFailedData",
  "EmailMessageSuppressedData",
  "EmailMessageDeliveredData",
  "EmailMessageBouncedData",
  "EmailMessageComplainedData",
  "EmailInboundReceivedData",
];

interface Operation {
  id: string;
  method: string;
  path: string;
  op: Doc;
}

describe("email service contract", () => {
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
    doc = parse(await readFile(emailFile, "utf8"));
    ops = [];
    for (const [path, item] of Object.entries<Doc>(doc.paths)) {
      for (const [method, op] of Object.entries<Doc>(item)) {
        ops.push({ id: op.operationId, method, path, op });
      }
    }
    byId = Object.fromEntries(ops.map((o) => [o.id, o]));
    manifest = await json("services", "email", "manifest.json");
    registration = await json("generated", "event-types", "email.event-types.json");
    check = schemaValidator(doc, "email.openapi");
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
    expect(Object.keys(result.files)).toContain("Constellation.Email.openapi.yaml");
    for (const model of eventModels) expect(result.schemaFiles, model).toContain(`${model}.json`);
    expect(await Promise.all(folders.map(snapshot))).toEqual(before);
    await SwaggerParser.validate(emailFile);
  });

  // U2
  it("U2: operation IDs, methods, and paths", () => {
    expect(ops.map((o) => o.id).sort()).toEqual([...expected.map((e) => e[0]), providerOp].sort());
    expect(ops.length).toBe(20);
    for (const [id, method, path, , success] of expected) {
      expect(byId[id].method, id).toBe(method);
      expect(byId[id].path, id).toBe(path);
      expect(byId[id].op.responses[success], id).toBeDefined();
    }
  });

  // U3
  it("U3: scopes of the operations are in the manifest", () => {
    const keys = new Set(manifest.permissions.map((p: Doc) => p.key));
    for (const [id, , , scope] of expected) {
      expect(byId[id].op["x-required-scopes"], id).toEqual([scope]);
      expect(keys.has(scope), scope).toBe(true);
    }
  });

  // U4
  it("U4: no-store headers on each response, also the error responses", () => {
    for (const [id] of expected) {
      for (const [status, response] of Object.entries<Doc>(byId[id].op.responses)) {
        const headers = response.headers ?? {};
        expect(headers["Cache-Control"]?.schema.enum, `${id} ${status}`).toEqual(["no-store"]);
        expect(headers["Pragma"]?.schema.enum, `${id} ${status}`).toEqual(["no-cache"]);
      }
    }
  });

  // U5
  it("U5: path and query parameters against an allow list", () => {
    for (const o of ops) {
      const names = (o.op.parameters ?? [])
        .map(resolveParam)
        .filter((p: Doc) => p.in !== "header")
        .map((p: Doc) => `${p.in}:${p.name}`)
        .sort();
      const want = [
        ...(o.path.includes("{id}") ? ["path:id"] : []),
        ...(o.path.includes("{provider}") ? ["path:provider"] : []),
        ...(o.path.includes("{index}") ? ["path:index"] : []),
        ...(queryAllow[o.id] ?? []).map((q) => `query:${q}`),
      ].sort();
      expect(names, o.id).toEqual(want);
    }
    expect(Object.keys(doc.paths).join(" ")).not.toContain("address");
  });

  // U6
  it("U6: the manifest", () => {
    expect(checkCommon("PermissionManifest")(manifest)).toBe(true);
    expect(manifest.app).toBe("email");
    const keys: string[] = manifest.permissions.map((p: Doc) => p.key);
    expect(keys).toHaveLength(10);
    for (const key of keys) expect(key.startsWith("email:"), key).toBe(true);
    const roles = Object.fromEntries(
      manifest.defaultRoles.map((r: Doc) => [r.key, r.permissions]),
    );
    expect(Object.keys(roles).sort()).toEqual(["admin", "inbound_reader", "sender", "viewer"]);
    for (const list of Object.values<string[]>(roles)) {
      for (const key of list) expect(keys).toContain(key);
    }
    expect(roles.sender).not.toContain("email:message:read_all");
    expect([...roles.sender].sort()).toEqual([
      "email:message:read",
      "email:message:send",
      "email:template:read",
    ]);
    expect([...roles.admin].sort()).toEqual([...keys].sort());
    expect(roles.viewer).toContain("email:message:read_all");
    expect(roles.viewer).toHaveLength(5);
  });

  // U7
  it("U7: send request examples", async () => {
    const validate = check("SendMessageRequest");
    const base = { from: "noreply@example.com", to: ["a@example.com"] };
    const tpl = { key: "welcome", variables: { name: "Ada" } };
    const content = { subject: "Hello", text: "Hello" };
    const addr = (n: number) => `${"e".repeat(n - 12)}@example.com`;
    const many = Array.from({ length: 51 }, (_, i) => `u${i}@example.com`);
    const vars = (n: number) =>
      Object.fromEntries(Array.from({ length: n }, (_, i) => [`v${i}`, "x"]));
    const cases: [number, unknown, boolean][] = [
      [1, { ...base, template: tpl }, true],
      [2, { ...base, content }, true],
      [3, { ...base, template: tpl, content }, false],
      [4, { ...base }, false],
      [5, { ...base, content, to: many }, false],
      [6, { ...base, content: { ...content, subject: "s".repeat(999) } }, false],
      [7, { ...base, content, to: [addr(255)] }, false],
      [8, { ...base, content, to: many.slice(0, 50) }, true],
      [9, { ...base, content: { ...content, subject: "s".repeat(998) } }, true],
      [10, { ...base, content, to: [addr(254)] }, true],
      [11, { ...base, content: { subject: "Hello" } }, false],
      [12, { ...base, content, to: [] }, false],
      [13, { ...base, template: { key: "welcome", variables: { n: 1 } } }, false],
      [14, { ...base, content, fromName: "A\r\nBcc: victim@evil.test" }, false],
      [15, { ...base, content: { ...content, subject: "Hi\r\nBcc: victim@evil.test" } }, false],
      [16, { ...base, content, to: ["a@example.com\r\nBcc: victim@evil.test"] }, false],
      [17, { ...base, content, threading: { inReplyTo: "<a@b>\r\nBcc: victim@evil.test" } }, false],
      [18, { ...base, content, threading: { references: ["<a@b>\nBcc: victim@evil.test"] } }, false],
      [19, { ...base, content, replyTo: "a@example.com\u0000" }, false],
      [20, { ...base, content, threading: { references: ["r".repeat(999)] } }, false],
      [21, { ...base, content, threading: { inReplyTo: "<a@b>", references: ["<a@b>"] } }, true],
      [22, { ...base, template: { key: "welcome", variables: {} } }, true],
      [23, { ...base, template: { key: "welcome", variables: { a: "v".repeat(10001) } } }, false],
      [24, { ...base, template: { key: "welcome", variables: { a: "v".repeat(10000) } } }, true],
      [25, { ...base, template: { key: "welcome", variables: vars(51) } }, false],
      [26, { ...base, template: { key: "welcome", variables: vars(50) } }, true],
    ];
    for (const [n, value, ok] of cases) expect(validate(value), `case ${n}`).toBe(ok);
    const examples = await json("test", "examples", "email-send.json");
    for (const value of Object.values(examples)) expect(validate(value)).toBe(true);
  });

  // U8
  it("U8: the registration file", () => {
    expect(registration.eventTypes.map((t: Doc) => t.type)).toEqual([
      "email.message.sent",
      "email.message.failed",
      "email.message.suppressed",
      "email.message.delivered",
      "email.message.bounced",
      "email.message.complained",
      "email.inbound.received",
    ]);
    expect(registration.source).toBe("/email");
    expect(registration.app).toBe("email");
    expect(checkCommon("EventTypeRegistration")(registration)).toBe(true);
    for (const entry of registration.eventTypes) {
      const text = JSON.stringify(entry.dataSchema);
      expect(text, entry.type).not.toContain('"$id"');
      expect(entry.dataSchema.unevaluatedProperties, entry.type).toEqual({ not: {} });
      const refs = [...text.matchAll(/"\$(?:dynamicRef|ref)":"([^"]*)"/g)].map((m) => m[1]);
      for (const ref of refs) {
        expect(ref.startsWith("#/$defs/"), `${entry.type} ${ref}`).toBe(true);
        const name = ref.slice("#/$defs/".length);
        expect(entry.dataSchema.$defs?.[name], `${entry.type} ${ref}`).toBeDefined();
      }
      expect(checkSchema(entry.dataSchema), entry.type).toEqual([]);
      expect(Buffer.byteLength(text)).toBeLessThan(64 * 1024);
    }
  });

  // U9
  it("U9: event data examples and the named CloudEvent models", async () => {
    const examples = await json("test", "examples", "email-events.json");
    const list = await json("services", "email", "events", "event-types.json");
    expect(list.map((item: Doc) => item.data)).toEqual(eventModels);
    for (const item of list) {
      const entry = registration.eventTypes.find((t: Doc) => t.type === item.type);
      const validate = new Ajv2020({ strict: true, validateFormats: false }).compile(
        entry.dataSchema,
      );
      const { valid, invalid } = examples[item.data];
      expect(valid.length, item.data).toBeGreaterThan(0);
      for (const value of valid) expect(validate(value), item.data).toBe(true);
      for (const { rule, value } of invalid) {
        expect(validate(value), `${item.data}: ${rule}`).toBe(false);
      }
      const event = item.data.replace("Data", "Event");
      expect(doc.components.schemas[event].properties.data.allOf, event).toEqual([
        { $ref: `#/components/schemas/${item.data}` },
      ]);
    }
    const all = JSON.stringify(registration);
    for (const word of ['"address":{', '"subject":{', '"text":{', '"html":{']) {
      expect(all, word).not.toContain(word);
    }
  });

  // U10
  it("U10: the idempotency header and its responses", () => {
    const op = byId["Messages_send"].op;
    const header = (op.parameters ?? []).map(resolveParam).find((p: Doc) => p.in === "header");
    expect(header.name).toBe("Idempotency-Key");
    expect(header.required ?? false).toBe(false);
    expect(header.schema.minLength).toBe(1);
    expect(header.schema.maxLength).toBe(255);
    expect(op.responses["409"].headers["Retry-After"].required).toBe(true);
    expect(op.responses["422"]).toBeDefined();
    expect(op.description).toContain("idempotency_key_reused");
    expect(op.description).toContain("idempotency_request_in_progress");
  });

  // U12
  it("U12: no email provider in the contract", async () => {
    const words = /\b(ses|sns|smtp|aws|amazon|s3|x-amz[a-z-]*)\b/i;
    const hits: string[] = [];
    const walk = (node: unknown, path: string): void => {
      if (Array.isArray(node)) {
        node.forEach((v, i) => {
          if (typeof v === "string" && words.test(v)) hits.push(`${path}[${i}]`);
          walk(v, `${path}[${i}]`);
        });
      } else if (node && typeof node === "object") {
        for (const [key, value] of Object.entries(node)) {
          if (words.test(key)) hits.push(`${path}.${key}`);
          if (typeof value === "string" && words.test(value)) hits.push(`${path}.${key}`);
          walk(value, `${path}.${key}`);
        }
      }
    };
    walk(doc, "openapi");
    walk(registration, "registration");
    walk(manifest, "manifest");
    walk(await json("services", "email", "events", "event-types.json"), "event-types");
    expect(hits).toEqual([]);
  });

  // U17
  it("U17: sender rule value, template html clear, and recipients limit", () => {
    const rule = check("SenderRuleCreate");
    const ok = ["Example.com", "example.com", "mail.example.com", "noreply@example.com", "a+b@example.com"];
    for (const value of ok) expect(rule({ app: "helpdesk", kind: "domain", value }), value).toBe(true);
    const bad = ["example", "a b@example.com", "x@example.com\n", "@example.com", ".example.com"];
    for (const value of bad) expect(rule({ app: "helpdesk", kind: "domain", value }), value).toBe(false);
    const create = byId["SenderRules_create"].op.description;
    expect(create).toContain("no subdomain match and no suffix match");
    const update = check("TemplateUpdate");
    expect(update({ html: "" })).toBe(true);
    expect(update({ html: "<p>x</p>" })).toBe(true);
    expect(update({ subject: "a\nb" })).toBe(false);
    expect(doc.components.schemas.Message.properties.recipients.maxItems).toBe(50);
    expect(byId["Suppressions_lookup"].op.responses["429"]).toBeDefined();
  });

  // U18
  it("U18: the admin write operations give an audit entry", () => {
    const actions: [string, string][] = [
      ["SenderRules_create", "email:sender_rule:create"],
      ["SenderRules_delete", "email:sender_rule:delete"],
      ["Suppressions_create", "email:suppression:create"],
      ["Suppressions_delete", "email:suppression:delete"],
      ["Templates_create", "email:template:create"],
      ["Templates_update", "email:template:update"],
      ["Templates_delete", "email:template:delete"],
    ];
    for (const [id, action] of actions) {
      expect(byId[id].op.description, id).toContain(`audit entry with the action \`${action}\``);
    }
  });

  // U13
  it("U13: the send request body is a oneOf of two models", () => {
    const body = byId["Messages_send"].op.requestBody.content["application/json"].schema;
    expect(body.$ref).toBe("#/components/schemas/SendMessageRequest");
    const union = doc.components.schemas.SendMessageRequest;
    expect(union.oneOf).toHaveLength(2);
    const required = union.oneOf.map(
      (m: Doc) => doc.components.schemas[m.$ref.split("/").pop()!].required,
    );
    expect(required[0]).toContain("template");
    expect(required[0]).not.toContain("content");
    expect(required[1]).toContain("content");
    expect(required[1]).not.toContain("template");
  });

  // U14
  it("U14: data names are valid model names with output files", async () => {
    const list = await json("services", "email", "events", "event-types.json");
    const result = await compileEntry(join(root, "main.tsp"));
    for (const item of list) {
      expect(item.data).toMatch(/^[A-Za-z_][A-Za-z0-9_]*$/);
      expect(result.schemaFiles).toContain(`${item.data}.json`);
    }
  });

  // U15
  it("U15: Retry-After on 429 and 503", () => {
    for (const o of ops) {
      const r503 = o.op.responses["503"].headers["Retry-After"];
      expect(r503.required ?? false, o.id).toBe(false);
      const r429 = o.op.responses["429"];
      if (r429) expect(r429.headers["Retry-After"].required, o.id).toBe(true);
    }
    expect(byId["Messages_send"].op.responses["429"]).toBeDefined();
  });

  // U16
  it("U16: doc comments of the message operations", () => {
    const send = byId["Messages_send"].op.description;
    expect(send).toContain("total of `to`, `cc`, and `bcc` is a maximum of 50");
    expect(send).toContain("no `app` claim gives 422 `sender_not_allowed`");
    for (const id of ["Messages_get", "Messages_list"]) {
      const text = byId[id].op.description;
      expect(text, id).toContain("`app` claim");
      expect(text, id).toContain("email:message:read_all");
      expect(text, id).toContain("24 hours");
    }
  });

  // U1 of issue 25
  it("U1a: the provider notification operation has no auth, the others have BearerAuth", () => {
    expect(byId[providerOp].op.security).toEqual([{}]);
    for (const o of ops) {
      if (o.id === providerOp) continue;
      expect(o.op.security ?? doc.security, o.id).toEqual([{ BearerAuth: [] }]);
    }
  });

  // U2 of issue 25
  it("U2a: provider notification path, method, and the provider key pattern", () => {
    const found = byId[providerOp];
    expect(found.method).toBe("post");
    expect(found.path).toBe("/v1/provider-notifications/{provider}");
    const param = resolveParam(found.op.parameters[0]);
    expect(param.in).toBe("path");
    expect(param.name).toBe("provider");
    const schema = param.schema.$ref
      ? doc.components.schemas[param.schema.$ref.split("/").pop()!]
      : param.schema;
    expect(schema.enum).toBeUndefined();
    const re = new RegExp(schema.pattern);
    for (const ok of ["abc", "a1_b", "a".repeat(32)]) expect(re.test(ok), ok).toBe(true);
    for (const bad of ["ABC", "1a", "a".repeat(33), ""]) expect(re.test(bad), bad).toBe(false);
  });

  // U3 of issue 25
  it("U3a: provider notification request body", () => {
    const op = byId[providerOp].op;
    expect(Object.keys(op.requestBody.content)).toEqual(["text/plain"]);
    expect(op.requestBody.content["text/plain"].schema).toEqual({ type: "string" });
    expect(op.description).toContain("512 KiB");
  });

  // U4 of issue 25
  it("U4a: provider notification responses and no-store headers", () => {
    const responses = byId[providerOp].op.responses;
    expect(Object.keys(responses).sort()).toEqual(
      ["204", "400", "403", "413", "429", "500", "503"].sort(),
    );
    for (const [status, response] of Object.entries<Doc>(responses)) {
      expect(response.headers["Cache-Control"].schema.enum, status).toEqual(["no-store"]);
      expect(response.headers["Pragma"].schema.enum, status).toEqual(["no-cache"]);
    }
    expect(responses["429"].headers["Retry-After"].required).toBe(true);
    expect(responses["503"].headers["Retry-After"].required ?? false).toBe(false);
  });

  // R3, R5 to R9
  it("U6a: provider notification problem codes, check order, and audit text", () => {
    const op = byId[providerOp].op;
    for (const code of ["invalid_notification", "notification_refused", "content_too_large"]) {
      expect(op.description, code).toContain(code);
    }
    expect(op.description).not.toContain("provider_not_configured");
    expect(op.description).toContain("in this order");
    expect(op.description).toContain("source IP address");
    expect(op.description).toContain("email:provider_notification:receive");
    expect(op.description).toContain("older than a configured time window");
    expect(op.responses["403"].description).toBe(
      "The service refused the notification. The request has no principal. The problem does not say which check failed. The response has the no-store headers.",
    );
  });

  // U5 of issue 25
  it("U5a: provider notification has no scope and no header parameter", () => {
    const op = byId[providerOp].op;
    expect(op["x-required-scopes"]).toBeUndefined();
    const params = (op.parameters ?? []).map(resolveParam);
    expect(params.filter((p: Doc) => p.in === "header")).toEqual([]);
    expect(params.filter((p: Doc) => p.in === "query")).toEqual([]);
  });

  // U1b
  // The CI check "no uncommitted change after npm run build" makes sure that the generated files are current.
  it("U1b: the generated email files include the inbound additions", () => {
    expect(doc.components.schemas.EmailInboundReceivedData).toBeDefined();
    expect(doc.components.schemas.InboundMessage).toBeDefined();
  });

  // U2b
  it("U2b: the inbound operations have the scope and the success status", () => {
    const inbound = expected.filter((e) => e[0].startsWith("InboundMessages_"));
    expect(inbound).toHaveLength(4);
    for (const [id, , , scope, success] of inbound) {
      expect(byId[id].op["x-required-scopes"], id).toEqual([scope]);
      expect(byId[id].op.responses[success], id).toBeDefined();
      expect(byId[id].op.responses["404"] !== undefined, id).toBe(id !== "InboundMessages_list");
    }
  });

  // U5b
  it("U5b: path and query parameter details of the inbound operations", () => {
    const att = byId["InboundMessages_getAttachment"].op.parameters.map(resolveParam);
    const index = att.find((p: Doc) => p.name === "index");
    expect(index.schema.type).toBe("integer");
    expect(index.schema.minimum).toBe(0);
    expect(index.schema.maximum).toBe(199);
    const list = byId["InboundMessages_list"].op;
    const params = list.parameters.map(resolveParam);
    for (const name of ["receivedFrom", "receivedTo"]) {
      const p = params.find((q: Doc) => q.name === name);
      expect(p.schema.type).toBe("string");
      expect(p.schema.format).toBe("date-time");
    }
    for (const word of ["inclusive", "exclusive", "invalid_parameter"]) {
      expect(list.description, word).toContain(word);
    }
  });

  // U6b
  it("U6b: the download responses", async () => {
    const conv = await readFile(join(root, "docs", "conventions.md"), "utf8");
    expect(conv).toContain("a raw email message uses the content type `message/rfc822` (RFC 2046)");
    const raw = byId["InboundMessages_getRaw"].op.responses["200"];
    expect(Object.keys(raw.content)).toEqual(["message/rfc822"]);
    expect(raw.headers["Content-Disposition"]).toBeDefined();
    expect(raw.headers["X-Content-Type-Options"].schema.enum).toEqual(["nosniff"]);
    const att = byId["InboundMessages_getAttachment"].op;
    expect(Object.keys(att.responses["200"].content)).toEqual(["application/octet-stream"]);
    expect(att.responses["200"].headers["Content-Disposition"]).toBeDefined();
    expect(att.responses["200"].headers["X-Content-Type-Options"].schema.enum).toEqual(["nosniff"]);
    expect(att.description).toContain("attachment_not_found");
    for (const word of ["path", "control character", "RFC 8187", String.raw`\p{Cf}`, String.raw`\p{Zl}`, "leading dots", "reserved device name", "verdicts.virus"]) {
      expect(att.description, word).toContain(word);
    }
  });

  // U7b
  it("U7b: examples of InboundMessage and InboundMessageSummary", () => {
    const message = check("InboundMessage");
    const summary = check("InboundMessageSummary");
    const verdicts = { spam: "pass", virus: "pass", spf: "pass", dkim: "pass", dmarc: "none" };
    const addr = { address: "a@example.com", name: "Ada" };
    const base = {
      id: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      receivedAt: "2026-01-01T00:00:00Z",
      recipients: ["help@example.com"],
      from: [addr],
      autoSubmitted: false,
      verdicts,
      sizeBytes: 100,
      textTruncated: false,
      htmlTruncated: false,
      attachments: [],
    };
    const many = (n: number) => Array.from({ length: n }, () => addr);
    expect(message(base)).toBe(true);
    expect(message({ ...base, from: [] })).toBe(true);
    expect(message({ ...base, from: many(2) })).toBe(true);
    expect(message({ ...base, from: many(101) })).toBe(false);
    expect(message({ ...base, subject: "a\nb" })).toBe(false);
    expect(message({ ...base, to: many(101) })).toBe(false);
    expect(message({ ...base, sizeBytes: -1 })).toBe(false);
    for (const [name, value] of [
      ["bidi in subject", "a\u202Eb"],
      ["zero width in subject", "a\u200Bb"],
      ["C1 in subject", "a\u0085b"],
      ["U+2028 in subject", "a\u2028b"],
    ]) {
      expect(message({ ...base, subject: value }), name).toBe(false);
    }
    expect(message({ ...base, subject: "Grüße 日本" })).toBe(true);
    const att = { index: 0, contentType: "application/pdf", sizeBytes: 1, inline: false };
    const withName = (filename: string) => message({ ...base, attachments: [{ ...att, filename }] });
    for (const bad of ["..", ".", "../../etc/cron.d/x", "C:\\Windows\\x.exe", "invoice\u202Efdp.exe", 'a"b', "a.", "a ", ".hidden", "a\u0085b"]) {
      expect(withName(bad), bad).toBe(false);
    }
    for (const good of ["invoice.pdf", "a", "report 2026.final.txt", "日本.txt"]) expect(withName(good), good).toBe(true);
    const withType = (contentType: string) => message({ ...base, attachments: [{ ...att, contentType }] });
    for (const good of ["application/pdf", "image/svg+xml", "text/html"]) expect(withType(good), good).toBe(true);
    for (const bad of ["text/html	", "Text/HTML", "text/html; charset=utf-8", "noslash", "a b/c"]) {
      expect(withType(bad), bad).toBe(false);
    }
    const big = (n: number) => "a".repeat(n);
    expect(message({ ...base, text: big(2097152), html: big(2097152) })).toBe(true);
    expect(message({ ...base, text: big(2097153) })).toBe(false);
    expect(message({ ...base, html: big(2097153) })).toBe(false);
    const item = {
      id: base.id,
      receivedAt: base.receivedAt,
      recipientCount: 1,
      sizeBytes: 0,
      attachmentCount: 0,
      isReply: false,
      autoSubmitted: false,
      verdicts,
    };
    expect(summary(item)).toBe(true);
    const props = Object.keys(doc.components.schemas.InboundMessageSummary.properties);
    for (const name of ["subject", "from", "to", "cc", "recipients"]) expect(props).not.toContain(name);
    expect(summary({ ...item, sizeBytes: -1 })).toBe(false);
  });

  // U8b
  it("U8b: the verdict values", () => {
    expect(doc.components.schemas.InboundVerdict.enum).toEqual([
      "pass",
      "fail",
      "gray",
      "none",
      "unavailable",
    ]);
  });

  // U9b
  it("U9b: inbound event data examples", () => {
    const entry = registration.eventTypes.find((t: Doc) => t.type === "email.inbound.received");
    const validate = new Ajv2020({ strict: true, validateFormats: false }).compile(entry.dataSchema);
    const base = {
      inboundMessageId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      recipientCount: 1,
      sizeBytes: 0,
      attachmentCount: 0,
      hasText: true,
      hasHtml: false,
      isReply: false,
      autoSubmitted: false,
      verdicts: { spam: "pass", virus: "pass", spf: "none", dkim: "none", dmarc: "fail" },
    };
    const cases: [string, Doc, boolean][] = [
      ["base", base, true],
      ["100 recipients", { ...base, recipientCount: 100 }, true],
      ["200 attachments", { ...base, attachmentCount: 200 }, true],
      ["0 recipients", { ...base, recipientCount: 0 }, false],
      ["101 recipients", { ...base, recipientCount: 101 }, false],
      ["201 attachments", { ...base, attachmentCount: 201 }, false],
      ["negative size", { ...base, sizeBytes: -1 }, false],
      ["unknown verdict", { ...base, verdicts: { ...base.verdicts, spam: "bad" } }, false],
      ["from", { ...base, from: "a@example.com" }, false],
      ["subject", { ...base, subject: "x" }, false],
      ["messageIdHeader", { ...base, messageIdHeader: "<a@b>" }, false],
    ];
    for (const [name, value, ok] of cases) expect(validate(value), name).toBe(ok);
  });

  // U10b
  it("U10b: the doc text of the inbound event", () => {
    const data = doc.components.schemas.EmailInboundReceivedData.description;
    expect(data).toContain("stored and parsed");
    expect(data).toContain("virus verdict `fail`");
    expect(data).toContain("each virus verdict other than `fail`");
    expect(data).toContain("checks `verdicts.virus`");
    const entry = registration.eventTypes.find((t: Doc) => t.type === "email.inbound.received");
    expect(entry.description).toContain("stored and parsed");
    expect(entry.description).toContain("virus verdict `fail`");
  });

  // U11b
  it("U11b: the inbound roles", () => {
    const roles = Object.fromEntries(manifest.defaultRoles.map((r: Doc) => [r.key, r.permissions]));
    expect(roles.inbound_reader).toEqual(["email:inbound:read"]);
    expect(roles.admin).toContain("email:inbound:read");
    expect(roles.viewer).not.toContain("email:inbound:read");
  });

  // U12b
  it("U12b: the doc text of the provider notification operation", () => {
    const text = byId[providerOp].op.description;
    expect(text).toContain("email:provider_notification:receive");
    expect(text).toContain("inbound message");
    expect(text).toContain("kind of change");
    expect(text).not.toContain("email:provider-notification:receive");
    expect(text).toContain("configured source of the configured account");
    expect(text).toContain("configured store location");
  });

  // U13b
  it("U13b: the doc text of the inbound read operations", () => {
    for (const [id] of expected.filter((e) => e[0].startsWith("InboundMessages_"))) {
      const text = byId[id].op.description;
      expect(text, id).toContain("stored and parsed");
      if (id !== "InboundMessages_list") expect(text, id).toContain("inbound_message_not_found");
      if (id === "InboundMessages_get" || id === "InboundMessages_getRaw") expect(text, id).toContain("If `verdicts.virus` is not `pass`");
    }
  });

  // U14b
  it("U14b: each audit action text matches the audit writer pattern", () => {
    const pattern = /^(?:[a-z][a-z0-9_]*:[a-z][a-z0-9_]*:[a-z][a-z0-9_]*|identity:admin)$/;
    for (const o of ops) {
      const found = [...String(o.op.description ?? "").matchAll(/action `([^`]*)`/g)];
      for (const m of found) expect(m[1], o.id).toMatch(pattern);
    }
    expect(String(byId[providerOp].op.description)).toMatch(/action `email:provider_notification:receive`/);
    for (const [id] of expected.filter((e) => e[0].startsWith("InboundMessages_"))) {
      expect(String(byId[id].op.description ?? ""), id).toContain("email:inbound_message:read");
    }
  });

  // U1 and U2 of issue 41
  it("U1: Message has the optional field messageIdHeader", () => {
    const schema = doc.components.schemas.Message;
    expect(schema.properties.messageIdHeader).toBeDefined();
    expect(schema.required).not.toContain("messageIdHeader");
    const base = {
      id: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      senderApp: "helpdesk",
      status: "sent",
      from: "support@example.com",
      recipients: [],
      attempts: 1,
      sendAt: "2026-11-27T10:15:00Z",
      createdAt: "2026-11-27T10:15:00Z",
      updatedAt: "2026-11-27T10:15:00Z",
    };
    const validate = check("Message");
    expect(validate({ ...base, messageIdHeader: "<0101abc@email.amazonses.com>" })).toBe(true);
    expect(validate(base)).toBe(true);
    expect(validate({ ...base, messageIdHeader: "<a@b>\r<c@d>" })).toBe(false);
  });
});
