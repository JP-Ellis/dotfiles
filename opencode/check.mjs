// Run `node opencode/check.mjs` to test the home, work and personal profiles.
// Deploy into a temporary home. Capture OpenCode's prompts locally to verify
// the shared instructions and ensure only work sessions see Grafana skills.
import assert from "node:assert/strict";
import { execFile } from "node:child_process";
import { mkdtemp, readFile, rm, unlink, writeFile } from "node:fs/promises";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { text } from "node:stream/consumers";
import { promisify } from "node:util";

const run = promisify(execFile);
const root = new URL("../", import.meta.url);
const home = await mkdtemp(join(tmpdir(), "opencode-check-"));
const env = {
  PATH: process.env.PATH,
  HOME: home,
  PROFILE_TEST_KEY: "local",
};
let prompt;
const server = createServer(async (req, res) => {
  const { messages, tools } = JSON.parse(await text(req));
  if (tools) prompt = JSON.stringify(messages);
  const choices = [
    { index: 0, delta: { content: "ok" }, finish_reason: "stop" },
  ];
  res.writeHead(200, { "Content-Type": "text/event-stream" });
  res.end(`data: ${JSON.stringify({ choices })}\n\ndata: [DONE]\n\n`);
});

async function deploy(...packages) {
  const local = join(home, "local.toml");
  await writeFile(
    local,
    `packages = ${JSON.stringify(["claude", ...packages])}`,
  );
  await run(
    "dotter",
    [
      "--local-config",
      local,
      "--cache-file",
      join(home, "cache.toml"),
      "--cache-directory",
      join(home, "cache"),
      "--post-deploy",
      join(home, "no-hook"),
      "deploy",
      "-q",
    ],
    { cwd: root, env },
  );
}

async function markInstructions(dir) {
  const file = join(home, dir, "CLAUDE.md");
  const instructions = await readFile(file, "utf8");
  // Replace the temporary symlink before marking each profile's copy.
  await unlink(file);
  await writeFile(file, `${instructions}\nProfile marker: ${dir}\n`);
}

async function check(profile) {
  const personal = profile === "personal";
  const cli = personal ? join(home, ".local/bin/popencode") : "opencode";
  async function invoke(...args) {
    const flags = personal || args[1] === "paths" ? [] : ["--standalone"];
    const { stdout } = await run(cli, [...flags, ...args], {
      cwd: home,
      env,
      timeout: 30000,
    });
    return stdout.trim();
  }

  prompt = undefined;
  await invoke("run", "--title", "Check", "-m", "fixture/test", "Hello");
  assert.ok(prompt, `${profile}: no model request`);
  assert.deepEqual(prompt.match(/Profile marker: [.\w-]+/g), [
    `Profile marker: ${personal ? ".claude-personal" : ".claude"}`,
  ]);
  for (const marker of [
    "generic type annotations",
    "Never use `unwrap",
    "secondary-review",
    "tracking-sync",
    "diataxis",
  ]) {
    assert.ok(prompt.includes(marker), `${profile}: missing ${marker}`);
  }
  assert.equal(prompt.includes("grafana-eng"), profile === "work");
  const agents = JSON.parse(await invoke("debug", "agents"));
  const build = agents.find((agent) => agent.id === "build");
  for (const resource of ["git add -A *", "rtk git add -A *"]) {
    assert.ok(
      build.permissions.some(
        (rule) =>
          rule.action === "shell" &&
          rule.resource === resource &&
          rule.effect === "deny",
      ),
    );
  }
  if (personal) {
    const config = JSON.parse(await invoke("debug", "config"));
    assert.ok(
      config.some(
        ({ info }) =>
          info?.providers?.["claude-agent"]?.settings?.configDir ===
          "~/.claude-personal",
      ),
    );
  }
  return invoke("debug", "paths", "db");
}

try {
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const fixture = {
    name: "Fixture",
    env: ["PROFILE_TEST_KEY"],
    package: "@opencode/ai/providers/openai-compatible",
    settings: { baseURL: `http://127.0.0.1:${server.address().port}/v1` },
    models: { test: { name: "Test" } },
  };
  await writeFile(
    join(home, "opencode.json"),
    JSON.stringify({ providers: { fixture } }),
  );
  await deploy("claude-home");
  await markInstructions(".claude");
  await check("home");
  await unlink(join(home, ".claude/CLAUDE.md"));
  await deploy("claude-work", "claude-personal");
  await markInstructions(".claude");
  await markInstructions(".claude-personal");
  assert.notEqual(await check("work"), await check("personal"));
  console.log("check: ok");
} finally {
  server.close();
  await rm(home, { recursive: true, force: true });
}
