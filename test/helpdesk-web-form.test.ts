import Ajv2020 from "ajv/dist/2020.js";
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { parse } from "yaml";
import { beforeAll, describe, expect, it } from "vitest";
import { root, schemaValidator, type Doc } from "./helpers.js";

const openapiDir = join(root, "generated", "openapi");
const webOps = ["WebForm_createChallenge", "WebForm_submit"];

/** List the operations of an OpenAPI document that break the public operation rule. */
function publicRuleProblems(doc: Doc, defaultSecurity: Doc = doc.security): string[] {
  const problems: string[] = [];
  for (const item of Object.values<Doc>(doc.paths ?? {})) {
    for (const op of Object.values<Doc>(item)) {
      const security = op.security ?? defaultSecurity ?? [];
      const noAuth = security.length === 1 && Object.keys(security[0]).length === 0;
      const marked = op["x-public-operation"] === true;
      if (noAuth !== marked) problems.push(`${op.operationId}: security and x-public-operation differ`);
      if (marked && op["x-required-scopes"] !== undefined) {
        problems.push(`${op.operationId}: public operation has x-required-scopes`);
      }
    }
  }
  return problems;
}

describe("helpdesk web form contract", () => {
  let doc: Doc;
  let ops: Record<string, Doc>;
  let check: (name: string) => (value: unknown) => boolean;
  let registration: Doc;

  beforeAll(async () => {
    doc = parse(await readFile(join(openapiDir, "Constellation.Helpdesk.openapi.yaml"), "utf8"));
    ops = {};
    for (const item of Object.values<Doc>(doc.paths)) {
      for (const op of Object.values<Doc>(item)) ops[op.operationId] = op;
    }
    check = schemaValidator(doc, "helpdesk.openapi");
    registration = JSON.parse(
      await readFile(join(root, "generated", "event-types", "helpdesk.event-types.json"), "utf8"),
    );
  });

  // U1
  it("U1: WebFormChallenge has 5 required properties with the limits of D2", () => {
    const schema = doc.components.schemas.WebFormChallenge;
    expect([...schema.required].sort()).toEqual(
      ["algorithm", "challenge", "maxnumber", "salt", "signature"],
    );
    const hash = "a".repeat(64);
    const good = { algorithm: "SHA-256", challenge: hash, maxnumber: 50000, salt: "s?e=1", signature: hash };
    const validate = check("WebFormChallenge");
    expect(validate(good)).toBe(true);
    expect(validate({ ...good, algorithm: "SHA-512" })).toBe(true);
    expect(validate({ ...good, challenge: "A".repeat(64) })).toBe(false);
    expect(validate({ ...good, challenge: "a".repeat(63) })).toBe(false);
    expect(validate({ ...good, signature: "g".repeat(64) })).toBe(false);
    expect(validate({ ...good, maxnumber: 999 })).toBe(false);
    expect(validate({ ...good, maxnumber: 10000001 })).toBe(false);
    expect(validate({ ...good, salt: "" })).toBe(false);
    expect(validate({ ...good, salt: "s".repeat(201) })).toBe(false);
    const algorithm = doc.components.schemas.WebFormChallengeAlgorithm;
    expect(JSON.stringify(algorithm)).toContain("SHA-256");
    expect(algorithm.description).toContain("accept an unknown value");
  });

  // U2
  it("U2: WebFormSubmission has 5 required properties and the optional website", () => {
    const schema = doc.components.schemas.WebFormSubmission;
    expect([...schema.required].sort()).toEqual(["email", "name", "proof", "subject", "text"]);
    expect(Object.keys(schema.properties)).toContain("website");
    const validate = check("WebFormSubmission");
    const good = { name: "Ada", email: "ada@example.com", subject: "s", text: "t", proof: "p" };
    expect(validate(good)).toBe(true);
    expect(validate({ ...good, website: "" })).toBe(true);
    expect(validate({ ...good, website: "w".repeat(200) })).toBe(true);
    expect(validate({ ...good, website: "w".repeat(201) })).toBe(false);
    expect(validate({ ...good, name: "n".repeat(201) })).toBe(false);
    expect(validate({ ...good, name: "" })).toBe(false);
    expect(validate({ ...good, email: "ab" })).toBe(false);
    expect(validate({ ...good, email: "e".repeat(255) })).toBe(false);
    expect(validate({ ...good, subject: "s".repeat(201) })).toBe(false);
    expect(validate({ ...good, text: "t".repeat(10000) })).toBe(true);
    expect(validate({ ...good, text: "t".repeat(10001) })).toBe(false);
    expect(validate({ ...good, proof: "p".repeat(2001) })).toBe(false);
  });

  // U3
  it("U3: both operations are public and have no scope", () => {
    for (const id of webOps) {
      expect(ops[id].security, id).toEqual([{}]);
      expect(ops[id]["x-public-operation"], id).toBe(true);
      expect(ops[id]["x-required-scopes"], id).toBeUndefined();
    }
    expect(Object.keys(doc.paths)).toContain("/v1/public/web-form/challenges");
    expect(Object.keys(doc.paths)).toContain("/v1/public/web-form/submissions");
  });

  // U4
  it("U4: WebForm_submit responses", () => {
    const responses = ops["WebForm_submit"].responses;
    expect(Object.keys(responses).sort()).toEqual(
      ["202", "404", "413", "415", "422", "429", "500", "503"],
    );
    for (const status of ["404", "413", "415", "422", "429", "500", "503"]) {
      expect(Object.keys(responses[status].content), status).toEqual(["application/problem+json"]);
      expect(responses[status].content["application/problem+json"].schema.$ref, status).toBeDefined();
    }
    expect(responses["429"].headers["Retry-After"].required).toBe(true);
  });

  // U5
  it("U5: TicketChannel has web and TicketMessageKind has customer_web", () => {
    expect(check("TicketChannel")("web")).toBe(true);
    expect(check("TicketChannel")("fax")).toBe(false);
    expect(check("TicketMessageKind")("customer_web")).toBe(true);
    expect(check("TicketMessageKind")("customer_fax")).toBe(false);
  });

  // U6
  it("U6: message.received data accepts the channel web", () => {
    const entry = registration.eventTypes.find((t: Doc) => t.type === "helpdesk.message.received");
    const ajv = new Ajv2020({ strict: true, validateFormats: false });
    const validate = ajv.compile(entry.dataSchema);
    const base = {
      ticketId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
      number: 1,
      messageId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a92",
      ticketCreated: true,
    };
    expect(validate({ ...base, channel: "web" })).toBe(true);
    expect(validate({ ...base, channel: "email" })).toBe(true);
    expect(validate({ ...base, channel: "api" })).toBe(false);
  });

  // U9
  it("U9: WebForm_createChallenge responses and the 202 with no body", () => {
    const responses = ops["WebForm_createChallenge"].responses;
    expect(Object.keys(responses).sort()).toEqual(["200", "404", "429", "500", "503"]);
    expect(responses["200"].content["application/json"].schema.$ref).toBe(
      "#/components/schemas/WebFormChallenge",
    );
    expect(ops["WebForm_submit"].responses["202"].content).toBeUndefined();
    expect(ops["WebForm_createChallenge"].requestBody).toBeUndefined();
  });

  // U10
  it("U10: no-store headers on each response of the 2 operations", () => {
    for (const id of webOps) {
      for (const [status, response] of Object.entries<Doc>(ops[id].responses)) {
        expect(response.headers["Cache-Control"].schema.enum, `${id} ${status}`).toEqual(["no-store"]);
        expect(response.headers["Pragma"].schema.enum, `${id} ${status}`).toEqual(["no-cache"]);
      }
    }
  });

  // U11
  it("U11: doc text of the checks, the address rule, and the CORS rule", () => {
    const text: string = ops["WebForm_submit"].description;
    const marks = [
      "(1) The web form is on", "(2) The body size", "(3) The rate limit for each client IP",
      "(4) The media type", "(5) The decode", "(6) The proof", "(7) The hidden field",
      "(8) The limits for each email address",
    ];
    let last = -1;
    for (const mark of marks) {
      const at = text.indexOf(mark);
      expect(at, mark).toBeGreaterThan(last);
      last = at;
    }
    for (const word of ["web_form_disabled", "content_too_large", "rate_limited", "validation_failed", "invalid_proof"]) {
      expect(text, word).toContain(word);
    }
    expect(text).toContain("The email address is not verified");
    expect(text).toContain("CORS preflight");
    expect(ops["WebForm_createChallenge"].description).toContain("CORS preflight");
    expect(ops["WebForm_createChallenge"].description).toContain("expiry time");
  });

  // U12
  it("U12: doc text of the events and the audit entries", () => {
    const text: string = ops["WebForm_submit"].description;
    for (const word of [
      "helpdesk.customer.created", "helpdesk.ticket.created", "helpdesk.message.received",
      "helpdesk:customer:create", "helpdesk:ticket:create", "`system`",
      "no ticket, no audit entry, and no event",
    ]) {
      expect(text, word).toContain(word);
    }
  });

  // U13
  it("U13: x-public-operation is true if and only if the security requirement is empty, in all services", async () => {
    const names = (await readdir(openapiDir)).filter((n) => n.endsWith(".openapi.yaml"));
    expect(names.length).toBeGreaterThan(5);
    let publicCount = 0;
    for (const name of names) {
      const file = parse(await readFile(join(openapiDir, name), "utf8"));
      expect(publicRuleProblems(file), name).toEqual([]);
      for (const item of Object.values<Doc>(file.paths ?? {})) {
        for (const op of Object.values<Doc>(item)) publicCount += op["x-public-operation"] ? 1 : 0;
      }
    }
    // pager 1, email 1, identity 7, helpdesk 2
    expect(publicCount).toBe(11);
    const bad = {
      security: [{ BearerAuth: [] }],
      paths: {
        "/a": { get: { operationId: "A", security: [{}] } },
        "/b": { get: { operationId: "B", "x-public-operation": true } },
        "/c": { get: { operationId: "C", security: [{}], "x-public-operation": true, "x-required-scopes": [] } },
      },
    };
    expect(publicRuleProblems(bad)).toEqual([
      "A: security and x-public-operation differ",
      "B: security and x-public-operation differ",
      "C: public operation has x-required-scopes",
    ]);
  });

  // U14
  it("U14: doc text of the message model and the event channel", () => {
    const message = doc.components.schemas.TicketMessage;
    expect(message.description).toContain("web form");
    expect(message.description).toContain("not verified");
    for (const field of ["customerId", "senderVerified", "text"]) {
      expect(message.properties[field].description, field).toContain("customer_web");
    }
    expect(message.properties.senderVerified.description).toContain("always `false`");
    const schema = registration.eventTypes.find((t: Doc) => t.type === "helpdesk.message.received");
    const text = JSON.stringify(schema);
    expect(text).toContain("registration file");
    expect(text).toContain("must not refuse an event because of an unknown channel");
  });

  // U15
  it("U15: shared error models exist once and the 429 uses HelpdeskTooManyRequests", () => {
    for (const name of ["HelpdeskContentTooLarge", "HelpdeskUnsupportedMediaType"]) {
      expect(doc.components.schemas[name], name).toBeDefined();
    }
    const schemaNames = Object.keys(doc.components.schemas);
    for (const name of ["HelpdeskContentTooLarge", "HelpdeskUnsupportedMediaType"]) {
      expect(schemaNames.filter((n) => n === name), name).toHaveLength(1);
    }
    for (const id of webOps) {
      for (const header of ["Cache-Control", "Pragma"]) {
        expect(ops[id].responses["429"].headers[header], `${id} ${header}`).toBeDefined();
      }
      expect(ops[id].responses["429"].headers["Retry-After"].required, id).toBe(true);
      expect(ops[id].responses["429"].content["application/problem+json"].schema.$ref, id).toBe(
        ops["TicketMessages_reply"].responses["429"].content["application/problem+json"].schema.$ref,
      );
    }
  });

  // R5, R6, R7
  it("states the rules for the reply subject, the client IP, and the proof cost", () => {
    expect(ops["WebForm_submit"].description).toContain("does not copy the submitted `subject`");
    expect(ops["TicketMessages_reply"].description).toContain("does not copy the subject");
    for (const id of webOps) {
      expect(ops[id].description, id).toContain("connection peer address");
      expect(ops[id].description, id).toContain("proxies that the operator configures");
    }
    expect(doc.components.schemas.WebFormChallenge.properties.maxnumber.description).toContain("much higher value");
  });
});
