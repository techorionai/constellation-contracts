import Ajv2020 from "ajv/dist/2020.js";
import { existsSync, readFileSync } from "node:fs";
import { readdir, readFile } from "node:fs/promises";
import { join } from "node:path";
import { parse } from "yaml";
import { describe, expect, it } from "vitest";
import { root, type Doc } from "./helpers.js";

/** The subject prefix of each event data model. */
const prefixes: Record<string, string> = {
  ApiTokenRevokedData: "api-tokens",
  TicketCreatedData: "tickets",
  TicketUpdatedData: "tickets",
  TicketStatusChangedData: "tickets",
  CustomerCreatedData: "customers",
  CustomerUpdatedData: "customers",
  EmailMessageSentData: "messages",
  EmailMessageFailedData: "messages",
  EmailMessageSuppressedData: "messages",
  EmailMessageDeliveredData: "messages",
  EmailMessageBouncedData: "messages",
  EmailMessageComplainedData: "messages",
  EmailInboundReceivedData: "inbound-messages",
  WebhookEndpointCreatedData: "webhook-endpoints",
  WebhookEndpointUpdatedData: "webhook-endpoints",
  WebhookEndpointDeletedData: "webhook-endpoints",
  WebhookEndpointEnabledData: "webhook-endpoints",
  WebhookEndpointDisabledData: "webhook-endpoints",
  WebhookEndpointSecretRotatedData: "webhook-endpoints",
  PagerAlertTriggeredData: "alerts",
  PagerAlertAcknowledgedData: "alerts",
  PagerAlertResolvedData: "alerts",
  PagerNotificationFailedData: "notifications",
  PagerNotificationChannelDisabledData: "notification-channels",
};

const services = (
  await readdir(join(root, "services"), { withFileTypes: true })
)
  .filter((d) => d.isDirectory())
  .map((d) => d.name)
  .filter((n) =>
    existsSync(join(root, "services", n, "events", "event-types.json")),
  )
  .sort();
const uuid = "0192f4c0-7b1a-7c3e-9a55-3f2d1c0b9a88";

const read = async (...parts: string[]) =>
  readFile(join(root, ...parts), "utf8");

interface Item {
  service: string;
  data: string;
  event: string;
  doc: Doc;
  examples: Doc;
}

const items: Item[] = [];
for (const service of services) {
  const name = service[0].toUpperCase() + service.slice(1);
  const doc = parse(
    await read("generated", "openapi", `Constellation.${name}.openapi.yaml`),
  );
  const examples = JSON.parse(
    await read("test", "examples", `${service}-events.json`),
  );
  const types = JSON.parse(
    await read("services", service, "events", "event-types.json"),
  );
  for (const t of types) {
    items.push({
      service,
      data: t.data,
      event: t.data.replace(/Data$/, "Event"),
      doc,
      examples,
    });
  }
}

const compile = (doc: Doc, name: string) =>
  new Ajv2020({ strict: false, validateFormats: false }).compile({
    ...doc.components.schemas[name],
    components: doc.components,
  });

describe("event models of all services", () => {
  // U5
  it("U5: the loop has 24 types", () => {
    expect(items).toHaveLength(24);
    const found = items.map((i) => i.data).sort();
    const known = Object.keys(prefixes).sort();
    expect(
      found.filter((d) => !known.includes(d)),
      "event type with no subject prefix in the test",
    ).toEqual([]);
    expect(found).toEqual(known);
  });

  describe.each(items)("$data", (item) => {
    const { doc, data, event } = item;
    const prefix = prefixes[data];

    // U1
    it("U1: the OpenAPI data model is closed", () => {
      expect(doc.components.schemas[data].additionalProperties).toBe(false);
    });

    // U2
    it("U2: an extra field fails with Ajv", () => {
      const check = compile(doc, data);
      const value = item.examples[data].valid[0];
      expect(check(value)).toBe(true);
      expect(check({ ...value, x: 1 })).toBe(false);
    });

    // U3
    it("U3: the event model has a data reference and a subject pattern", () => {
      const props = doc.components.schemas[event].properties;
      expect(JSON.stringify(props.data)).toContain(
        `"$ref":"#/components/schemas/${data}"`,
      );
      expect(props.subject.pattern).toBeDefined();
    });

    // U4
    it("U4: the subject pattern", () => {
      const re = new RegExp(
        doc.components.schemas[event].properties.subject.pattern,
      );
      expect(re.test(`${prefix}/${uuid}`)).toBe(true);
      for (const bad of [
        `${prefix}/${uuid.toUpperCase()}`,
        `wrong/${uuid}`,
        uuid,
        `x/${prefix}/${uuid}`,
        `${prefix}/${uuid}/x`,
        `${prefix}/${uuid.replaceAll("-", "")}`,
        `${prefix}/`,
      ]) {
        expect(re.test(bad), bad).toBe(false);
      }
    });
  });

  // U6
  it("U6: shared and audit models stay open", () => {
    const email = items.find((i) => i.service === "email")!.doc;
    const common = parse(
      readFileSync(
        join(root, "generated", "openapi", "Constellation.Common.openapi.yaml"),
        "utf8",
      ),
    );
    const open = [
      email.components.schemas.InboundVerdicts,
      common.components.schemas.AuditEntryData,
      email.components.schemas.SendMessageRequest,
    ];
    for (const schema of open) {
      expect(schema).toBeDefined();
      expect(schema.additionalProperties).not.toBe(false);
    }
  });
});
