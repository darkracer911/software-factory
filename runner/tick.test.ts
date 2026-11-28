// Rauchtest für einen kompletten Runner-Durchlauf (tick) mit simulierter GitLab-API und simuliertem Docker.
// Ausführen: node --test runner/tick.test.ts   (eigener Prozess, weil er fetch und Bun global ersetzt)

import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
process.env.GITLAB_TOKEN = "glpat-smoke-smoke-smoke";
const log: string[] = [];
const docker: string[][] = [];
(globalThis as any).Bun = { spawn(cmd: string[]) {
  docker.push(cmd);
  const out = cmd[1] === "ps" ? "" : cmd[1] === "inspect" ? '[{"Id":"sha256:abcdef0123456789"}]' : "";
  return { stdout: new Blob([out]).stream(), stderr: new Blob([""]).stream(), kill() {}, exited: Promise.resolve(0) };
} };
(globalThis as any).fetch = async (url: string, init: any = {}) => {
  const path = decodeURIComponent(String(url).replace(/^https:\/\/[^/]+\/api\/v4\//, ""));
  const m = init.method ?? "GET"; log.push(`${m} ${path} ${init.body ?? ""}`);
  let out: any = [];
  if (m === "GET" && path.startsWith("projects/g/s/p/issues?labels=factory&")) out = [{ iid: 3, title: "T", description: "Spec: features/PROJ-1/spec.md", web_url: "https://gl/g/s/p/-/issues/3", labels: ["factory"] }];
  else if (path === "projects/g/s/p/labels") out = m === "POST" ? { id: 1 } : [];
  else if (path === "projects/g/s/p/boards") out = [{ id: 7, name: "Development" }];
  else if (path.endsWith("/boards/7/lists")) out = m === "POST" ? { id: 99 } : [];
  else if (path === "projects/g/s/p") out = { default_branch: "main" };
  return new Response(JSON.stringify(out), { status: m === "POST" ? 201 : 200 });
};
const { tick, loadConfig, setFactoryLogin } = await import("./main.ts");
import { writeFileSync } from "node:fs";
test("Ein Durchlauf legt Labels und Board an, setzt den Status und startet die Prüfung", async () => {
  const dir = mkdtempSync(join(tmpdir(), "c-"));
  writeFileSync(join(dir, "c.json"), JSON.stringify({ repos: ["g/s/p"], dataDir: join(dir, "data") }));
  const cfg = loadConfig(join(dir, "c.json"));
  setFactoryLogin("fabot");
  await tick(cfg);
  const lbl = log.filter((l) => l.startsWith("POST projects/g/s/p/labels")).length;
  assert.equal(lbl, 1 + 1 + 10 + 3, "factory + factory-ticket + 10 Status + 3 Schritt-Labels");
  assert.equal(log.filter((l) => l.includes("/boards/7/lists") && l.startsWith("POST")).length, 10, "10 Board-Spalten");
  assert.ok(log.some((l) => l.startsWith("PUT projects/g/s/p/issues/3") && l.includes('"add_labels":"factory::new"')), "Status new gesetzt");
  assert.ok(log.some((l) => l.startsWith("PUT projects/g/s/p/issues/3") && l.includes('"add_labels":"factory::checking"')), "Status checking gesetzt");
  assert.ok(log.some((l) => l.startsWith("POST projects/g/s/p/issues/3/notes") && l.includes("software-factory:claimed")), "Claim-Kommentar");
  const run = docker.find((c) => c[1] === "run");
  assert.ok(run, "docker run");
  const joined = run!.join(" ");
  assert.ok(joined.includes("GITLAB_HOST=gitlab.com") && joined.includes("-e GITLAB_TOKEN") && joined.includes("REPO=g/s/p") && joined.includes("sf.phase=check"));
  assert.ok(!joined.includes("glpat-"), "Token steht nicht in der Docker-Kommandozeile");
});
