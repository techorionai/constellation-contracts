import SwaggerParser from "@apidevtools/swagger-parser";
import Ajv2020 from "ajv/dist/2020.js";
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { parse } from "yaml";
import { beforeAll, describe, expect, it } from "vitest";
import {
  compileEntry,
  loadCommon,
  root,
  schemaValidator,
  type Doc,
} from "./helpers.js";

const identityFile = join(
  root,
  "generated",
  "openapi",
  "Constellation.Identity.openapi.yaml",
);

const json = async (...parts: string[]): Promise<Doc> =>
  JSON.parse(await readFile(join(root, ...parts), "utf8"));

const reasons = [
  "user",
  "admin",
  "user_disabled",
  "login_method_removed",
  "identity_link_removed",
];

describe("identity service events", () => {
  let doc: Doc;
  let registration: Doc;
  let examples: Doc;
  let entry: Doc;
  let validate: (value: unknown) => boolean;
  let checkCommon: (name: string) => (value: unknown) => boolean;

  beforeAll(async () => {
    doc = parse(await readFile(identityFile, "utf8"));
    registration = await json(
      "generated",
      "event-types",
      "identity.event-types.json",
    );
    examples = await json("test", "examples", "identity-events.json");
    entry = registration.eventTypes[0];
    validate = new Ajv2020({ strict: true, validateFormats: false }).compile(
      entry.dataSchema,
    );
    checkCommon = schemaValidator(await loadCommon(), "common.openapi");
  });

  // U1
  it("U1: the generated registration file", () => {
    expect(registration.app).toBe("identity");
    expect(registration.source).toBe("/identity");
    expect(registration.eventTypes).toHaveLength(1);
    expect(entry.type).toBe("identity.api_token.revoked");
    expect(checkCommon("EventTypeRegistration")(registration)).toBe(true);
    const text = JSON.stringify(entry.dataSchema);
    expect(entry.dataSchema.$schema).toBe(
      "https://json-schema.org/draft/2020-12/schema",
    );
    expect(text).not.toContain('"$id"');
    const refs = [...text.matchAll(/"\$(?:dynamicRef|ref)":"([^"]*)"/g)].map(
      (m) => m[1],
    );
    for (const ref of refs) expect(ref.startsWith("#/"), ref).toBe(true);
  });

  // U2
  it("U2: each reason value is valid", () => {
    for (const reason of reasons) {
      expect(
        validate({
          tokenId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
          userId: "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a89",
          reason,
        }),
        reason,
      ).toBe(true);
    }
  });

  // U3
  it("U3: invalid data is refused", () => {
    const { invalid } = examples.ApiTokenRevokedData;
    expect(invalid).toHaveLength(10);
    for (const { rule, value } of invalid) {
      expect(validate(value), rule).toBe(false);
    }
  });

  // U4
  it("U4: the build writes the generated file (the unit test command checks a clean tree)", async () => {
    const files = await readdir(join(root, "generated", "event-types"));
    expect(files).toContain("identity.event-types.json");
  });

  // U5
  it("U5: the data schema has only the three fields", () => {
    const fields = ["tokenId", "userId", "reason"];
    expect(Object.keys(entry.dataSchema.properties).sort()).toEqual(
      [...fields].sort(),
    );
    expect([...entry.dataSchema.required].sort()).toEqual([...fields].sort());
    for (const word of ["token", "tokenHash", "hash", "name", "scope"]) {
      expect(entry.dataSchema.properties, word).not.toHaveProperty(word);
    }
  });

  // U6
  it("U6: the OpenAPI file has the named event model", async () => {
    await SwaggerParser.validate(identityFile);
    expect(
      doc.components.schemas.ApiTokenRevokedEvent.properties.data.allOf,
    ).toEqual([{ $ref: "#/components/schemas/ApiTokenRevokedData" }]);
  });

  // U7
  it("U7: the emitter output and the examples", async () => {
    const result = await compileEntry(join(root, "main.tsp"));
    expect(result.diagnostics).toEqual([]);
    expect(result.schemaFiles).toContain("ApiTokenRevokedData.json");
    for (const value of examples.ApiTokenRevokedData.valid) {
      expect(validate(value)).toBe(true);
    }
    const event = examples.ApiTokenRevokedEvent;
    expect(checkCommon("CloudEventEnvelope")(event)).toBe(true);
    expect(event.type).toBe("identity.api_token.revoked");
    expect(event.source).toBe("/identity");
    expect(event.subject).toBe(`api-tokens/${event.data.tokenId}`);
    expect(validate(event.data)).toBe(true);
  });

  // U8
  it("U8: the docs name the event", async () => {
    const usage = await readFile(join(root, "docs", "usage.md"), "utf8");
    const conv = await readFile(join(root, "docs", "conventions.md"), "utf8");
    expect(usage).toContain("generated/event-types/identity.event-types.json");
    expect(conv).toContain("identity.api_token.revoked");
  });

  // R6 and R7
  it("R6: the OpenAPI data model is closed", () => {
    expect(
      doc.components.schemas.ApiTokenRevokedData.additionalProperties,
    ).toBe(false);
    const check = new Ajv2020({
      strict: false,
      validateFormats: false,
    }).compile({
      ...doc.components.schemas.ApiTokenRevokedData,
      components: undefined,
      properties: {
        tokenId: { type: "string" },
        userId: { type: "string" },
        reason: { type: "string" },
      },
    });
    const value = { ...examples.ApiTokenRevokedEvent.data };
    expect(check(value)).toBe(true);
    expect(check({ ...value, token: "secret" })).toBe(false);
  });

  it("R7: the subject has the pattern api-tokens/<uuid>", () => {
    const props =
      doc.components.schemas.ApiTokenRevokedEvent.properties.subject;
    const check = new Ajv2020({ strict: false }).compile({
      type: "string",
      pattern: props.pattern,
    });
    expect(props.pattern).toBeDefined();
    expect(check(examples.ApiTokenRevokedEvent.subject)).toBe(true);
    for (const bad of [
      "tok_secretvalue",
      "api-tokens/tok_secretvalue",
      "api-tokens/",
      "api-tokens/0192F4C0-7B1A-7C3E-9A55-3F2D1C0B9A88",
      "x/api-tokens/0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88",
    ]) {
      expect(check(bad), bad).toBe(false);
    }
  });
});
