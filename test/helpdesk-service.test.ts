import SwaggerParser from "@apidevtools/swagger-parser";
import Ajv2020 from "ajv/dist/2020.js";
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { parse } from "yaml";
import { beforeAll, describe, expect, it } from "vitest";
import {
  compileEntry,
  loadCommon,
  makeAjv,
  root,
  schemaValidator,
  type Doc,
} from "./helpers.js";

const helpdeskFile = join(
  root,
  "generated",
  "openapi",
  "Constellation.Helpdesk.openapi.yaml",
);

const json = async (...parts: string[]): Promise<Doc> =>
  JSON.parse(await readFile(join(root, ...parts), "utf8"));

/** Replace the placeholders of the bad examples with long values. */
const fill = (value: unknown): unknown =>
  JSON.parse(
    JSON.stringify(value)
      .replace("SUBJECT201", "s".repeat(201))
      .replace('"TEXT262145"', JSON.stringify("t".repeat(262145)))
      .replace(
        '"ATTACHMENTS201"',
        JSON.stringify(
          Array.from({ length: 201 }, () => ({ contentType: "text/plain", sizeBytes: 1 })),
        ),
      )
      .replace("EMAIL255", `${"e".repeat(243)}@example.com`),
  );

/** Operation ID, method, path, scope, and success status. */
const expected: [string, string, string, string, string][] = [
  ["Customers_list", "get", "/v1/customers", "helpdesk:customer:read", "200"],
  ["Customers_get", "get", "/v1/customers/{customerId}", "helpdesk:customer:read", "200"],
  ["Customers_lookup", "post", "/v1/customers:lookup", "helpdesk:customer:read", "200"],
  ["Customers_create", "post", "/v1/customers", "helpdesk:customer:write", "201"],
  ["Customers_update", "patch", "/v1/customers/{customerId}", "helpdesk:customer:write", "200"],
  ["Tickets_list", "get", "/v1/tickets", "helpdesk:ticket:read", "200"],
  ["Tickets_get", "get", "/v1/tickets/{ticketId}", "helpdesk:ticket:read", "200"],
  ["Tickets_create", "post", "/v1/tickets", "helpdesk:ticket:write", "201"],
  ["Tickets_update", "patch", "/v1/tickets/{ticketId}", "helpdesk:ticket:write", "200"],
  ["TicketMessages_list", "get", "/v1/tickets/{ticketId}/messages", "helpdesk:ticket:read", "200"],
  ["TicketMessages_reply", "post", "/v1/tickets/{ticketId}/replies", "helpdesk:ticket:reply", "202"],
  ["SlaPolicies_list", "get", "/v1/sla-policies", "helpdesk:ticket:read", "200"],
  ["SlaPolicies_update", "put", "/v1/sla-policies/{priority}", "helpdesk:sla_policy:write", "200"],
  ["Teams_list", "get", "/v1/teams", "helpdesk:ticket:read", "200"],
  ["Teams_get", "get", "/v1/teams/{teamId}", "helpdesk:ticket:read", "200"],
  ["Teams_create", "post", "/v1/teams", "helpdesk:team:write", "201"],
  ["Teams_update", "patch", "/v1/teams/{teamId}", "helpdesk:team:write", "200"],
  ["Teams_delete", "delete", "/v1/teams/{teamId}", "helpdesk:team:write", "204"],
  ["TeamMembers_list", "get", "/v1/teams/{teamId}/members", "helpdesk:ticket:read", "200"],
  ["TeamMembers_add", "put", "/v1/teams/{teamId}/members/{principalId}", "helpdesk:team:write", "200"],
  ["TeamMembers_remove", "delete", "/v1/teams/{teamId}/members/{principalId}", "helpdesk:team:write", "204"],
  ["Tickets_assign", "put", "/v1/tickets/{ticketId}/assignment", "helpdesk:ticket:write", "200"],
];

const eventModels = [
  "TicketCreatedData",
  "TicketUpdatedData",
  "TicketStatusChangedData",
  "CustomerCreatedData",
  "CustomerUpdatedData",
  "MessageReceivedData",
  "ReplyCreatedData",
  "SlaBreachedData",
  "SlaPolicyUpdatedData",
  "TicketAssignedData",
];

interface Operation {
  id: string;
  method: string;
  path: string;
  op: Doc;
}

describe("helpdesk service contract", () => {
  let doc: Doc;
  let ops: Operation[];
  let byId: Record<string, Operation>;
  let manifest: Doc;
  let registration: Doc;
  let check: (name: string) => (value: unknown) => boolean;
  let checkCommon: (name: string) => (value: unknown) => boolean;

  beforeAll(async () => {
    doc = parse(await readFile(helpdeskFile, "utf8"));
    ops = [];
    for (const [path, item] of Object.entries<Doc>(doc.paths)) {
      for (const [method, op] of Object.entries<Doc>(item)) {
        ops.push({ id: op.operationId, method, path, op });
      }
    }
    byId = Object.fromEntries(ops.map((o) => [o.id, o]));
    manifest = await json("services", "helpdesk", "manifest.json");
    registration = await json(
      "generated",
      "event-types",
      "helpdesk.event-types.json",
    );
    check = schemaValidator(doc, "helpdesk.openapi");
    checkCommon = schemaValidator(await loadCommon(), "common.openapi");
  });

  // U141
  it("U141: both emitters compile and write no file in the repository", async () => {
    const snapshot = async (folder: string) =>
      Object.fromEntries(
        await Promise.all(
          (await readdir(folder)).map(
            async (name) =>
              [name, await readFile(join(folder, name), "utf8")] as const,
          ),
        ),
      );
    const folders = [
      join(root, "generated", "event-types"),
      join(root, "generated", "openapi"),
    ];
    const before = await Promise.all(folders.map(snapshot));
    const result = await compileEntry(join(root, "main.tsp"));
    expect(result.diagnostics).toEqual([]);
    expect(Object.keys(result.files)).toContain(
      "Constellation.Helpdesk.openapi.yaml",
    );
    for (const model of eventModels) {
      expect(result.schemaFiles, model).toContain(`${model}.json`);
    }
    expect(await Promise.all(folders.map(snapshot))).toEqual(before);
    await SwaggerParser.validate(helpdeskFile);
  });

  // U142
  it("U142: operation IDs, methods, and paths", () => {
    const publicIds = ops.filter((o) => o.op["x-public-operation"] === true).map((o) => o.id).sort();
    expect(publicIds).toEqual(["WebForm_createChallenge", "WebForm_submit"]);
    expect(ops.filter((o) => o.op["x-public-operation"] !== true).map((o) => o.id).sort()).toEqual(expected.map((e) => e[0]).sort());
    for (const [id, method, path] of expected) {
      expect(byId[id].method, id).toBe(method);
      expect(byId[id].path, id).toBe(path);
    }
  });

  // U143
  it("U143: scopes of the operations are in the manifest", () => {
    const keys = new Set(manifest.permissions.map((p: Doc) => p.key));
    for (const [id, , , scope] of expected) {
      expect(byId[id].op["x-required-scopes"], id).toEqual([scope]);
      expect(keys.has(scope), scope).toBe(true);
    }
  });

  // U144
  it("U144: error responses and doc comments", () => {
    for (const o of ops.filter((o) => o.op["x-public-operation"] !== true)) {
      expect(o.op.security ?? doc.security, o.id).toEqual([{ BearerAuth: [] }]);
      const retry = o.op.responses["503"].headers["Retry-After"];
      expect(retry.required ?? false, o.id).toBe(false);
      for (const [status, response] of Object.entries<Doc>(o.op.responses)) {
        if (Number(status) < 400) continue;
        expect(Object.keys(response.content), `${o.id} ${status}`).toEqual([
          "application/problem+json",
        ]);
      }
    }
    const codes: Record<string, string[]> = {
      Customers_list: ["invalid_page_token"],
      Customers_lookup: ["customer_not_found"],
      Customers_get: ["customer_not_found"],
      Customers_create: ["customer_email_taken", "validation_failed"],
      Customers_update: ["empty_update", "customer_not_found", "customer_email_taken"],
      Tickets_list: ["invalid_page_token", "invalid_parameter"],
      Tickets_get: ["ticket_not_found"],
      Tickets_create: ["customer_unknown", "validation_failed"],
      Tickets_update: ["empty_update", "ticket_not_found"],
      TicketMessages_list: ["invalid_page_token", "invalid_parameter", "ticket_not_found"],
      TicketMessages_reply: ["ticket_not_found", "ticket_closed", "validation_failed"],
      SlaPolicies_list: [],
      SlaPolicies_update: ["sla_policy_not_found", "validation_failed"],
      Teams_list: ["invalid_page_token"],
      Teams_get: ["team_not_found"],
      Teams_create: ["team_name_taken", "validation_failed"],
      Teams_update: ["empty_update", "team_not_found", "team_name_taken", "validation_failed"],
      Teams_delete: ["team_not_found", "team_in_use"],
      TeamMembers_list: ["team_not_found"],
      TeamMembers_add: ["team_not_found", "team_member_limit", "team_member_type_conflict", "validation_failed"],
      TeamMembers_remove: ["team_not_found", "team_member_not_found"],
      Tickets_assign: ["ticket_not_found", "ticket_closed", "validation_failed", "team_unknown", "assignee_not_member"],
    };
    for (const [id, words] of Object.entries(codes)) {
      for (const word of words) {
        expect(byId[id].op.description, `${id} ${word}`).toContain(word);
      }
      expect(byId[id].op.description, id).toContain("unavailable");
    }
    for (const id of ["Customers_update", "Tickets_update", "SlaPolicies_update", "Teams_update", "Tickets_assign"]) {
      expect(byId[id].op.description, id).toContain("no real change");
      expect(byId[id].op.description, id).toContain(
        "writes no event and no audit entry",
      );
    }
    expect(byId["Tickets_create"].op.responses["422"]).toBeDefined();
  });

  // U145
  it("U145: no-store headers on each response, also the error responses", () => {
    for (const [id] of expected) {
      const responses = Object.entries<Doc>(byId[id].op.responses);
      expect(responses.length, id).toBeGreaterThan(4);
      for (const [status, response] of responses) {
        const headers = response.headers ?? {};
        expect(headers["Cache-Control"]?.schema.enum, `${id} ${status}`).toEqual(["no-store"]);
        expect(headers["Pragma"]?.schema.enum, `${id} ${status}`).toEqual(["no-cache"]);
      }
    }
    for (const status of ["400", "401", "403", "404", "500", "503"]) {
      expect(byId["Customers_get"].op.responses[status], status).toBeDefined();
    }
    expect(Object.keys(doc.components.schemas)).not.toContain(
      "HelpdeskNoStoreHeaders",
    );
  });

  // U155
  it("U155: the email lookup is a POST with the email in the body", () => {
    const list = byId["Customers_list"].op;
    const names = (list.parameters ?? []).map((p: Doc) => p.name ?? p.$ref);
    expect(names.join(" ")).not.toContain("email");
    const lookup = byId["Customers_lookup"].op;
    expect(lookup.parameters ?? []).toEqual([]);
    expect(Object.keys(doc.paths).join(" ")).not.toContain("email");
    const body = lookup.requestBody.content["application/json"].schema;
    expect(body.$ref).toBe("#/components/schemas/CustomerLookup");
    const validate = check("CustomerLookup");
    expect(validate({ email: "ada@example.com" })).toBe(true);
    expect(validate({})).toBe(false);
    expect(validate({ email: "" })).toBe(false);
    expect(validate({ email: `${"e".repeat(243)}@example.com` })).toBe(false);
    expect(Object.keys(lookup.responses).sort()).toEqual(
      ["200", "400", "401", "403", "404", "500", "503"],
    );
  });

  // U146
  it("U146: the manifest", () => {
    expect(checkCommon("PermissionManifest")(manifest)).toBe(true);
    expect(manifest.app).toBe("helpdesk");
    const keys: string[] = manifest.permissions.map((p: Doc) => p.key);
    expect([...keys].sort()).toEqual([
      "helpdesk:customer:read",
      "helpdesk:customer:write",
      "helpdesk:sla_policy:write",
      "helpdesk:team:write",
      "helpdesk:ticket:read",
      "helpdesk:ticket:reply",
      "helpdesk:ticket:write",
    ]);
    const roles = Object.fromEntries(
      manifest.defaultRoles.map((r: Doc) => [r.key, r.permissions]),
    );
    expect(Object.keys(roles).sort()).toEqual(["admin", "support_agent", "viewer"]);
    for (const list of Object.values<string[]>(roles)) {
      for (const key of list) expect(keys).toContain(key);
    }
    expect([...roles.admin].sort()).toEqual([...keys].sort());
    expect(keys).toHaveLength(7);
    expect(roles.admin).toHaveLength(7);
    expect(roles.support_agent).toHaveLength(5);
    expect(roles.support_agent).not.toContain("helpdesk:sla_policy:write");
    expect(roles.support_agent).not.toContain("helpdesk:team:write");
    expect(roles.viewer).not.toContain("helpdesk:team:write");
    expect(roles.viewer).not.toContain("helpdesk:sla_policy:write");
    expect([...roles.support_agent].sort()).toEqual(
      keys
        .filter((key) => key !== "helpdesk:sla_policy:write" && key !== "helpdesk:team:write")
        .sort(),
    );
    expect(roles.viewer).not.toContain("helpdesk:ticket:reply");
    expect([...roles.viewer].sort()).toEqual([
      "helpdesk:customer:read",
      "helpdesk:ticket:read",
    ]);
  });

  // U147
  for (const [schema, file] of [
    ["Ticket", "helpdesk-ticket.json"],
    ["Customer", "helpdesk-customer.json"],
    ["TicketMessage", "helpdesk-message.json"],
  ] as const) {
    it(`U147: examples for ${schema}`, async () => {
      const validate = check(schema);
      const { valid, invalid } = await json("test", "examples", file);
      expect(valid.length).toBeGreaterThan(0);
      for (const value of valid) expect(validate(value)).toBe(true);
      const ajv = makeAjv();
      ajv.addSchema(doc, "h.openapi");
      const fn = ajv.getSchema(`h.openapi#/components/schemas/${schema}`)!;
      for (const { field, value } of invalid) {
        expect(fn(fill(value)), field).toBe(false);
        const paths = (fn.errors ?? []).map((e) => e.instancePath);
        expect(paths, field).toContain(`/${field}`);
      }
    });
  }

  // U148
  it("U148: event data examples and the named CloudEvent models", async () => {
    const examples = await json("test", "examples", "helpdesk-events.json");
    const list = await json("services", "helpdesk", "events", "event-types.json");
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
      expect(doc.components.schemas[event].properties.data.allOf, event).toEqual([{
        $ref: `#/components/schemas/${item.data}`,
      }]);
    }
    expect(check("TicketStatus")("open")).toBe(true);
    expect(check("TicketStatus")("done")).toBe(false);
  });

  // U149
  it("U149: the generated registration file", async () => {
    expect(registration.eventTypes.map((t: Doc) => t.type)).toEqual([
      "helpdesk.ticket.created",
      "helpdesk.ticket.updated",
      "helpdesk.ticket.status_changed",
      "helpdesk.customer.created",
      "helpdesk.customer.updated",
      "helpdesk.message.received",
      "helpdesk.reply.created",
      "helpdesk.sla.breached",
      "helpdesk.sla_policy.updated",
      "helpdesk.ticket.assigned",
    ]);
    expect(registration.source).toBe("/helpdesk");
    expect(registration.app).toBe("helpdesk");
    expect(checkCommon("EventTypeRegistration")(registration)).toBe(true);
    const examples = await json("test", "examples", "helpdesk-events.json");
    const list = await json("services", "helpdesk", "events", "event-types.json");
    for (const item of list) {
      const entry = registration.eventTypes.find((t: Doc) => t.type === item.type);
      const text = JSON.stringify(entry.dataSchema);
      expect(text, item.type).not.toContain('"$id"');
      const refs = [...text.matchAll(/"\$(?:dynamicRef|ref)":"([^"]*)"/g)].map(
        (m) => m[1],
      );
      for (const ref of refs) {
        expect(ref.startsWith("#/"), `${item.type} ${ref}`).toBe(true);
      }
      expect(entry.dataSchema.$schema).toBe(
        "https://json-schema.org/draft/2020-12/schema",
      );
      const validate = new Ajv2020({ strict: true, validateFormats: false }).compile(
        entry.dataSchema,
      );
      const good = examples[item.data].valid[0];
      expect(validate(good), item.type).toBe(true);
      expect(validate({ ...good, extra: 1 }), `${item.type} extra`).toBe(false);
      expect(Buffer.byteLength(text)).toBeLessThan(64 * 1024);
    }
    expect(registration.eventTypes[0].dataSchema.properties.number.type).toBe(
      "integer",
    );
    // Decision D7: no free text and no personal data in the event data.
    const all = JSON.stringify(registration);
    for (const word of ['"subject":{', '"email":{', '"phone":{', '"name":{']) {
      expect(all, word).not.toContain(word);
    }
  });

  // U3 of issue 41
  it("U3: Ticket has the required field channel, TicketCreate has none", () => {
    expect(doc.components.schemas.Ticket.required).toContain("channel");
    expect(doc.components.schemas.TicketCreate.properties.channel).toBeUndefined();
    const validate = check("Ticket");
    const base = {
      id: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      number: 1,
      subject: "s",
      status: "open",
      priority: "normal",
      customerId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a89",
      createdAt: "2026-11-27T10:15:00Z",
      updatedAt: "2026-11-27T10:15:00Z",
    };
    expect(validate({ ...base, channel: "email" })).toBe(true);
    expect(validate({ ...base, channel: "web" })).toBe(true);
    expect(validate({ ...base, channel: "fax" })).toBe(false);
    expect(validate(base)).toBe(false);
  });

  // U4 and U5 of issue 41 (examples in U147), the limits of text and attachments
  it("U4: TicketMessage limits", () => {
    const validate = check("TicketMessage");
    const base = {
      id: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a92",
      ticketId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      kind: "customer_email",
      text: "t",
      textTruncated: false,
      attachments: [],
      createdAt: "2026-11-27T10:15:00Z",
    };
    const file = { contentType: "text/plain", sizeBytes: 1 };
    expect(validate({ ...base, text: "t".repeat(262144) })).toBe(true);
    expect(validate({ ...base, text: "t".repeat(262145) })).toBe(false);
    expect(validate({ ...base, attachments: Array(200).fill(file) })).toBe(true);
    expect(validate({ ...base, attachments: Array(201).fill(file) })).toBe(false);
    expect(validate({ ...base, kind: "agent_reply", deliveryStatus: "failed", failureCode: "sender_not_allowed" })).toBe(true);
    expect(validate({ ...base, failureCode: "Bad Code" })).toBe(false);
  });

  // U6 and U7 of issue 41
  it("U6: TicketMessages_list and TicketMessages_reply responses", () => {
    const list = byId["TicketMessages_list"].op;
    expect(Object.keys(list.responses).sort()).toEqual(
      ["200", "400", "401", "403", "404", "429", "500", "503"],
    );
    const reply = byId["TicketMessages_reply"].op;
    expect(Object.keys(reply.responses).sort()).toEqual(
      ["202", "400", "401", "403", "404", "409", "422", "429", "500", "503"],
    );
    for (const op of [list, reply]) {
      for (const status of ["429", "503"]) {
        expect(op.responses[status].headers["Retry-After"], status).toBeDefined();
      }
    }
    const validate = check("TicketReplyCreate");
    expect(validate({ text: "t".repeat(65536) })).toBe(true);
    expect(validate({ text: "t".repeat(65537) })).toBe(false);
    expect(validate({ text: "" })).toBe(false);
  });

  // U12 and U13 of issue 41
  it("U12: the reply has the optional Idempotency-Key header", () => {
    const params: Doc[] = byId["TicketMessages_reply"].op.parameters.map((p: Doc) =>
      p.$ref ? doc.components.parameters[p.$ref.split("/").pop()!] : p,
    );
    const header = params.find((p) => p.in === "header" && p.name === "Idempotency-Key")!;
    expect(header).toBeDefined();
    expect(header.required ?? false).toBe(false);
    expect(header.schema.minLength).toBe(1);
    expect(header.schema.maxLength).toBe(255);
    expect(header.schema.pattern).toBe("^[ -~]+$");
    const text = byId["TicketMessages_reply"].op.description;
    expect(text).toContain("422 `idempotency_key_reused`");
    expect(text).toContain("409 `idempotency_request_in_progress`");
    expect(text).toContain("`Retry-After`");
    expect(byId["TicketMessages_reply"].op.responses["409"].headers["Retry-After"]).toBeDefined();
  });

  // R3 of review 038: U10 failures for the event data MessageReceivedData
  it("R3: MessageReceivedData rejects an extra field and the channel api", () => {
    const entry = registration.eventTypes.find((t: Doc) => t.type === "helpdesk.message.received");
    const validate = new Ajv2020({ strict: true, validateFormats: false }).compile(entry.dataSchema);
    const base = {
      ticketId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      number: 42,
      messageId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a92",
      channel: "email",
      ticketCreated: true,
    };
    expect(validate(base)).toBe(true);
    expect(validate({ ...base, subject: "Hello" })).toBe(false);
    expect(validate({ ...base, channel: "api" })).toBe(false);
  });

  // R4, R6, R7, and R8 of review 038
  it("R4 and R6: the text and the senderVerified rules are in the doc text", () => {
    const props = doc.components.schemas["TicketMessage"].properties;
    expect(props.text.description).toContain("`(no text)`");
    expect(props.senderVerified.description).toContain("always sends `senderVerified`");
    expect(props.senderVerified.description).toContain("unless the value is `true`");
  });

  it("R7: the list of messages has a maximum pageSize of 50", () => {
    const params: Doc[] = byId["TicketMessages_list"].op.parameters.map((p: Doc) =>
      p.$ref ? doc.components.parameters[p.$ref.split("/").pop()!] : p,
    );
    const size = params.find((p) => p.name === "pageSize")!;
    expect(size.schema.maximum).toBe(50);
    expect(size.schema.minimum).toBe(1);
    expect(size.schema.default).toBe(20);
    expect(byId["TicketMessages_list"].op.description).toContain("maximum of 50");
  });

  it("R8: a key on another ticket gives idempotency_key_reused", () => {
    const text = byId["TicketMessages_reply"].op.description;
    expect(text).toContain("same request (path parameters and body)");
    expect(text).toContain("different `ticketId`");
  });

  // U14 of issue 41
  it("U14: TicketMessageAttachment file name and content type", () => {
    const validate = check("TicketMessageAttachment");
    const file = { contentType: "application/pdf", sizeBytes: 1 };
    expect(validate({ ...file, filename: "report.pdf" })).toBe(true);
    expect(validate({ ...file, filename: "a\nb.pdf" })).toBe(false);
    expect(validate({ ...file, filename: "a\u202eb.pdf" })).toBe(false);
    expect(validate({ ...file, contentType: "text plain" })).toBe(false);
  });

  // U15 of issue 41
  it("U15: response unions tell a client to accept an unknown value", () => {
    for (const name of [
      "TicketMessageKind",
      "TicketChannel",
      "TicketMessageDeliveryStatus",
      "TicketReplyFailureCode",
    ]) {
      expect(doc.components.schemas[name].description, name).toContain(
        "A client must accept an unknown value",
      );
    }
  });

  // U1 and U12 of issue 43
  it("U1: SlaPolicy and U12: SlaPolicyList and SlaPolicyUpdate", () => {
    const policy = doc.components.schemas.SlaPolicy;
    expect([...policy.required].sort()).toEqual(["priority", "updatedAt"]);
    for (const name of ["firstResponseMinutes", "resolutionMinutes"]) {
      expect(policy.properties[name].minimum, name).toBe(1);
      expect(policy.properties[name].maximum, name).toBe(525600);
      expect(doc.components.schemas.SlaPolicyUpdate.properties[name].minimum, name).toBe(1);
      expect(doc.components.schemas.SlaPolicyUpdate.properties[name].maximum, name).toBe(525600);
    }
    expect(doc.components.schemas.SlaPolicyUpdate.required ?? []).toEqual([]);
    const list = doc.components.schemas.SlaPolicyList.properties.items;
    expect(list.minItems).toBe(4);
    expect(list.maxItems).toBe(4);
    const validate = check("SlaPolicyUpdate");
    expect(validate({})).toBe(true);
    expect(validate({ firstResponseMinutes: 1, resolutionMinutes: 525600 })).toBe(true);
    expect(validate({ firstResponseMinutes: 0 })).toBe(false);
    expect(validate({ resolutionMinutes: 525601 })).toBe(false);
  });

  // U2 and U13 of issue 43
  it("U2: TicketSla and SlaTarget, U13: the rules are in the doc text", () => {
    const target = doc.components.schemas.SlaTarget;
    expect([...target.required].sort()).toEqual(["breached", "dueAt", "paused"]);
    for (const name of ["dueAt", "completedAt", "stoppedAt", "pausedAt"]) {
      expect(target.properties[name].format, name).toBe("date-time");
    }
    const text = doc.components.schemas.TicketSla.description;
    for (const word of [
      "Stop rule",
      "Pause rule",
      "Case 1",
      "Case 2",
      "Case 3",
      "calendar time",
      "A breach is final",
    ]) {
      expect(text, word).toContain(word);
    }
  });

  // U3 and U4 of issue 43
  it("U3: Ticket.sla and slaBreached, U4: authorType and actId", () => {
    expect(doc.components.schemas.Ticket.required).not.toContain("sla");
    expect(doc.components.schemas.Ticket.properties.sla).toBeDefined();
    const params: Doc[] = byId["Tickets_list"].op.parameters.map((p: Doc) =>
      p.$ref ? doc.components.parameters[p.$ref.split("/").pop()!] : p,
    );
    const filter = params.find((p) => p.name === "slaBreached")!;
    expect(filter.in).toBe("query");
    expect(filter.required ?? false).toBe(false);
    expect(filter.schema.type).toBe("boolean");
    const message = doc.components.schemas.TicketMessage.properties;
    expect(message.authorType).toBeDefined();
    expect(message.actId.minLength).toBe(1);
    expect(message.actId.maxLength).toBe(255);
    const type = doc.components.schemas.TicketMessageAuthorType;
    expect(type.description).toContain("A client must accept an unknown value");
    expect(check("TicketMessageAuthorType")("workflow")).toBe(true);
    expect(type.enum).toEqual(["user", "agent", "service", "workflow"]);
    // The schema lists the known values only. The description tells a client to accept a new value.
    expect(check("TicketMessageAuthorType")("robot")).toBe(false);
  });

  // U6 of issue 43
  it("U6: SlaPolicies_update responses and headers", () => {
    const update = byId["SlaPolicies_update"].op;
    expect(Object.keys(update.responses).sort()).toEqual(
      ["200", "400", "401", "403", "404", "422", "500", "503"],
    );
    const priority = update.parameters.find((p: Doc) => p.name === "priority");
    expect(priority.schema.maxLength).toBe(32);
    for (const id of ["SlaPolicies_list", "SlaPolicies_update"]) {
      const ok = byId[id].op.responses["200"];
      expect(ok.headers["Cache-Control"].schema.enum, id).toEqual(["no-store"]);
      expect(ok.headers["Pragma"].schema.enum, id).toEqual(["no-cache"]);
    }
  });

  // U8, U9, and U14 of issue 43
  it("U8: the SLA event data, U9: the subject pattern, U14: changedFields", () => {
    const find = (type: string) =>
      new Ajv2020({ strict: true, validateFormats: false }).compile(
        registration.eventTypes.find((t: Doc) => t.type === type).dataSchema,
      );
    const breached = find("helpdesk.sla.breached");
    const base = {
      ticketId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      number: 42,
      target: "first_response",
      priority: "high",
      dueAt: "2026-12-03T10:00:00Z",
    };
    expect(breached(base)).toBe(true);
    expect(breached({ ...base, extra: 1 })).toBe(false);
    expect(breached({ ...base, target: "other" })).toBe(false);
    for (const key of Object.keys(base)) {
      const { [key]: _removed, ...rest } = base as Doc;
      expect(breached(rest), key).toBe(false);
    }
    const updated = find("helpdesk.sla_policy.updated");
    const data = { priority: "urgent", changedFields: ["first_response_minutes"] };
    expect(updated(data)).toBe(true);
    expect(updated({ ...data, extra: 1 })).toBe(false);
    expect(updated({ ...data, changedFields: [] })).toBe(false);
    expect(updated({ ...data, changedFields: ["resolution_minutes", "resolution_minutes"] })).toBe(false);
    expect(updated({ ...data, changedFields: ["name"] })).toBe(false);
    const schemas = doc.components.schemas;
    expect(schemas.SlaPolicyUpdatedData.additionalProperties).toBe(false);
    expect(schemas.SlaBreachedData.additionalProperties).toBe(false);
    const subject = new RegExp(schemas.SlaPolicyUpdatedEvent.properties.subject.pattern);
    expect(subject.test("sla-policies/urgent")).toBe(true);
    expect(subject.test("sla-policies/x")).toBe(false);
  });

  const U1 = "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a93";
  const U2 = "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a94";
  const paramsOf = (id: string): Doc[] =>
    (byId[id].op.parameters ?? []).map((p: Doc) =>
      p.$ref ? doc.components.parameters[p.$ref.split("/").pop()!] : p,
    );

  // U1 of issue 47
  it("U1: Team limits", () => {
    const validate = check("Team");
    const base = { id: U1, name: "Support", memberCount: 0, createdAt: "2026-12-01T10:00:00Z", updatedAt: "2026-12-01T10:00:00Z" };
    expect(validate({ ...base, description: "d".repeat(500), memberCount: 200 })).toBe(true);
    expect(validate({ ...base, name: "n".repeat(100) })).toBe(true);
    expect(validate({ ...base, name: "" })).toBe(false);
    expect(validate({ ...base, name: "n".repeat(101) })).toBe(false);
    expect(validate({ ...base, description: "" })).toBe(false);
    expect(validate({ ...base, description: "d".repeat(501) })).toBe(false);
    expect(validate({ ...base, memberCount: 201 })).toBe(false);
    const create = check("TeamCreate");
    expect(create({ name: "n" })).toBe(true);
    expect(create({})).toBe(false);
    const update = check("TeamUpdate");
    expect(update({ description: "d" })).toBe(true);
    expect(doc.components.schemas.TeamUpdate.required ?? []).toEqual([]);
  });

  // U2 of issue 47
  it("U2: TeamMember and TeamPrincipalType", () => {
    const validate = check("TeamMember");
    const base = { principalId: U2, addedAt: "2026-12-01T10:00:00Z" };
    expect(validate({ ...base, principalType: "user" })).toBe(true);
    expect(validate({ ...base, principalType: "agent" })).toBe(true);
    expect(validate({ ...base, principalType: "workflow" })).toBe(false);
    const type = doc.components.schemas.TeamPrincipalType;
    expect(type.enum).toEqual(["user", "agent"]);
    expect(type.description).toContain("A client must accept an unknown value");
  });

  // U3 of issue 47
  it("U3: TicketAssignmentUpdate", () => {
    const validate = check("TicketAssignmentUpdate");
    expect(validate({})).toBe(true);
    expect(validate({ assigneeId: "me" })).toBe(true);
    expect(validate({ assigneeId: U2, teamId: U1 })).toBe(true);
    expect(validate({ assigneeId: "none" })).toBe(false);
    expect(validate({ assigneeId: "Me" })).toBe(false);
    expect(validate({ teamId: "me" })).toBe(false);
  });

  // U4 of issue 47
  it("U4: TeamMemberList has a maximum of 200 items", () => {
    const validate = check("TeamMemberList");
    const member = { principalId: U2, principalType: "user", addedAt: "2026-12-01T10:00:00Z" };
    expect(validate({ items: Array(200).fill(member) })).toBe(true);
    expect(validate({ items: Array(201).fill(member) })).toBe(false);
    expect(validate({ items: [] })).toBe(true);
    expect(doc.components.schemas.TeamMemberList.properties.cursor).toBeUndefined();
    expect(doc.components.schemas.TeamMemberList.properties.nextCursor).toBeUndefined();
  });

  // U5 of issue 47
  it("U5: Ticket.assignment is optional and needs assignedAt", () => {
    expect(doc.components.schemas.Ticket.required).not.toContain("assignment");
    expect(doc.components.schemas.TicketAssignment.required).toEqual(["assignedAt"]);
    const validate = check("TicketAssignment");
    expect(validate({ teamId: U1, assignedAt: "2026-12-01T10:00:00Z" })).toBe(true);
    expect(validate({ teamId: U1, assigneeId: U2, assigneeType: "user", assignedAt: "2026-12-01T10:00:00Z" })).toBe(true);
    expect(validate({ teamId: U1 })).toBe(false);
    // R3: the schema cannot enforce the pair, so the description says it
    const description = doc.components.schemas.TicketAssignment.description;
    expect(description).toContain("never writes one without the other");
    expect(description).toContain("only `assignedAt`");
  });

  // U6 of issue 47
  it("U6: the filters teamId and assigneeId of Tickets_list", () => {
    const params = paramsOf("Tickets_list");
    const team = params.find((p) => p.name === "teamId")!;
    expect(team.in).toBe("query");
    expect(team.required ?? false).toBe(false);
    expect(team.schema.format ?? doc.components.schemas.ResourceId.format).toBe("uuid");
    const assignee = params.find((p) => p.name === "assigneeId")!;
    expect(assignee.in).toBe("query");
    expect(assignee.required ?? false).toBe(false);
    const re = new RegExp(assignee.schema.pattern);
    for (const ok of ["me", "none", U2]) expect(re.test(ok), ok).toBe(true);
    for (const bad of ["bob", "Me", "ME", U2.toUpperCase(), ""]) expect(re.test(bad), bad).toBe(false);
  });

  // U19 of issue 47
  it("U19: the doc text rules of the assignment", () => {
    const assign = byId["Tickets_assign"].op.description;
    for (const word of ["`updatedAt`", "`helpdesk.ticket.updated`", "`me`", "with no change", "`team_unknown`", "`assignee_not_member`", "helpdesk:ticket:assign", "helpdesk.ticket.assigned"]) {
      expect(assign, word).toContain(word);
    }
    expect(assign.indexOf("compares the request")).toBeLessThan(assign.indexOf("`team_unknown`"));
    expect(assign.indexOf("`ticket_closed`")).toBeLessThan(assign.indexOf("compares the request"));
    const list = byId["Tickets_list"].op.description;
    expect(list).toContain("`me`");
    expect(list).toContain("empty page");
    expect(byId["Teams_update"].op.description).toContain("1 to 500 characters");
    expect(byId["Teams_delete"].op.description).toContain("`team_in_use`");
    expect(byId["TeamMembers_remove"].op.description).toContain("keep their assignee");
    // R1, R2, R4, R6
    expect(assign).toContain("same `principalType` in all teams");
    expect(assign).toContain("To clear such an assignee, send `{}`");
    expect(byId["TeamMembers_add"].op.description).toContain("any other team");
    expect(byId["Teams_list"].op.description).toContain("Unicode code point");
    expect(doc.components.schemas.TeamPage.description).toContain("Unicode code point");
    expect(byId["Teams_delete"].op.description).toContain("does not change `assignedAt` or `updatedAt`");
    expect(doc.components.schemas.TeamPrincipalType.description).toContain("applies to the producer only");
    for (const [id, action] of [
      ["Teams_create", "helpdesk:team:create"],
      ["Teams_update", "helpdesk:team:update"],
      ["Teams_delete", "helpdesk:team:delete"],
      ["TeamMembers_add", "helpdesk:team:add_member"],
      ["TeamMembers_remove", "helpdesk:team:remove_member"],
    ]) {
      expect(byId[id].op.description, id).toContain(action);
    }
  });

  // U10 of issue 47: a 204 response also has the no-store headers
  it("U10: the 204 responses have the no-store headers", () => {
    for (const id of ["Teams_delete", "TeamMembers_remove"]) {
      const r = byId[id].op.responses["204"];
      expect(r.headers["Cache-Control"].schema.enum, id).toEqual(["no-store"]);
      expect(r.headers["Pragma"].schema.enum, id).toEqual(["no-cache"]);
      expect(r.content, id).toBeUndefined();
    }
  });

  // U13 of issue 47
  it("U13: TicketAssignedData has IDs only and rejects extra fields", () => {
    const entry = registration.eventTypes.find((t: Doc) => t.type === "helpdesk.ticket.assigned");
    const validate = new Ajv2020({ strict: true, validateFormats: false }).compile(entry.dataSchema);
    const base = { ticketId: U1, number: 42 };
    expect(validate(base)).toBe(true);
    expect(validate({ ...base, teamId: U1, assigneeId: U2, assigneeType: "agent", previousTeamId: U1, previousAssigneeId: U2 })).toBe(true);
    expect(validate({ ...base, extra: 1 })).toBe(false);
    expect(validate({ ...base, assigneeType: "workflow" })).toBe(false);
    expect(JSON.stringify(entry.dataSchema)).not.toContain('"name":{');
  });

  // U18 of issue 47
  it("U18: no nullable, oneOf, anyOf, or const in the new schemas", () => {
    const names = [
      "Team", "TeamCreate", "TeamUpdate", "TeamPage", "TeamMember", "TeamMemberAdd",
      "TeamMemberList", "TicketAssignment", "TicketAssignmentUpdate", "Ticket", "TeamPrincipalType",
    ];
    const text = JSON.stringify(names.map((n) => doc.components.schemas[n]));
    for (const word of ["nullable", "oneOf", "anyOf", "const"]) {
      expect(text, word).not.toContain(`"${word}"`);
    }
    for (const id of ["Tickets_list", "Tickets_assign", "Teams_create", "TeamMembers_add"]) {
      const t = JSON.stringify(byId[id].op.parameters ?? []) + JSON.stringify(byId[id].op.requestBody ?? {});
      for (const word of ["nullable", "oneOf", "anyOf", "const"]) {
        expect(t, `${id} ${word}`).not.toContain(`"${word}"`);
      }
    }
  });
});
