import { readFile } from "node:fs/promises";

const BLOCKED_PATH = /\.luarc\.json|\.glualint\.json|lua[\\/]tests[\\/]/;
const HOT_HOOK = /(?:hook\.Add\s*\(\s*"(?:Think|Tick|HUDPaint|CalcView|RenderScreenspaceEffects|PreDraw[^"]*|PostDraw[^"]*)")|(?:function\s+[\w.:]*:\s*(?:Think|Tick)\s*\()/;
const ALLOC = /\b(?:Vector|Angle|Color|Material|Quaternion|CreateFont)\s*\(/;

function indentOf(line) {
  return line.match(/^[ \t]*/)[0].replace(/\t/g, "    ").length;
}

function gateWarnings(path, content) {
  const warnings = [];
  const lines = content.split(/\r?\n/);
  let hotIndent = -1;
  lines.forEach((line, i) => {
    if (hotIndent >= 0 && indentOf(line) <= hotIndent && /^\s*end\b/.test(line)) hotIndent = -1;
    if (hotIndent < 0 && HOT_HOOK.test(line)) hotIndent = indentOf(line);
    if (hotIndent >= 0 && ALLOC.test(line)) warnings.push(`line ${i + 1}: ${line.trim()} allocates in a hot hook`);
  });
  const netIdx = lines.findIndex((l) => /\bnet\.Receive\s*\(/.test(l));
  if (netIdx >= 0 && !/\butil\.AddNetworkString\s*\(/.test(content)) {
    warnings.push(`line ${netIdx + 1}: net.Receive without util.AddNetworkString in this file, confirm registration on the server`);
  }
  const base = path.split(/[\\/]/).pop() ?? "";
  if (base.startsWith("sv_")) {
    lines.forEach((line, i) => {
      const m = line.match(/\b(surface|draw|vgui|render|cam|markup)\s*\./);
      if (m) warnings.push(`line ${i + 1}: client library ${m[1]}. used in server file ${base}`);
      else if (/\bLocalPlayer\s*\(/.test(line)) warnings.push(`line ${i + 1}: LocalPlayer() used in server file ${base}`);
    });
  }
  if (base.startsWith("cl_") && /\butil\.AddNetworkString\s*\(/.test(content)) {
    warnings.push(`util.AddNetworkString in client file ${base}, register on the server`);
  }
  return warnings;
}

export const GluaGate = async ({ $ }) => ({
  "tool.execute.before": async (input, output) => {
    const filePath = output.args?.filePath ?? "";
    const command = input.tool === "bash" ? output.args?.command ?? "" : "";
    const patchText = input.tool === "apply_patch" ? output.args?.patchText ?? "" : "";
    if (BLOCKED_PATH.test(filePath) || BLOCKED_PATH.test(command) || BLOCKED_PATH.test(patchText)) {
      throw new Error("Blocked: lint config and tests are read-only for the agent");
    }
  },
  "tool.execute.after": async (input, output) => {
    const p = input.args?.filePath ?? output.metadata?.filePath ?? "";
    if (!p.endsWith(".lua")) return;
    const notes = [];
    const lint = await $`glualint ${p}`.nothrow().quiet();
    if (lint.exitCode !== 0) {
      notes.push(`glualint failed (${lint.exitCode}):\n${lint.stdout.toString()}${lint.stderr.toString()}`);
    }
    try {
      const content = await readFile(p, "utf8");
      notes.push(...gateWarnings(p, content));
    } catch {
      // unreadable file: lint result above still applies
    }
    if (notes.length) output.output += `\n[glua-gate]\n${notes.join("\n")}`;
  },
  "experimental.session.compacting": async (input, output) => {
    output.context.push(
      "Standing rule: earlier turns may be missing after compaction. Before answering about earlier work in this session, search the session record and files with grep. Do not claim a detail is absent until searched.",
    );
  },
});
