// Pushes Luau files from src/ into the open Roblox Studio place through the
// Studio MCP server (StudioMCP.exe over stdio). Usage:
//   node tools/studio-sync.mjs <studioId> [file ...]   (no files = sync all)
// Mapping (matches default.project.json):
//   src/shared/X.luau        -> ReplicatedStorage.X (ModuleScript)
//   src/serverstorage/X.luau -> ServerStorage.X (ModuleScript)
//   src/server/X.server.luau -> ServerScriptService.X (Script)
//   src/server/X.luau        -> ServerScriptService.X (ModuleScript)
//   src/client/X.client.luau -> StarterPlayer.StarterPlayerScripts.X (LocalScript)
//   src/client/X.luau        -> StarterPlayer.StarterPlayerScripts.X (ModuleScript)
// Subfolders become Folders. init.* files are not used.
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

import { fileURLToPath } from "node:url";
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const [studioId, ...only] = process.argv.slice(2);
if (!studioId) { console.error("need studio id"); process.exit(1); }

const bases = { serverstorage: "ServerStorage", shared: "ReplicatedStorage", server: "ServerScriptService", client: "StarterPlayer.StarterPlayerScripts" };
function walk(dir) { return fs.readdirSync(dir, { withFileTypes: true }).flatMap(d => d.isDirectory() ? walk(path.join(dir, d.name)) : [path.join(dir, d.name)]); }
let files = only.length ? only.map(f => path.resolve(root, f)) : walk(path.join(root, "src")).filter(f => f.endsWith(".luau"));

function target(file) {
  const rel = path.relative(path.join(root, "src"), file).split(path.sep);
  const base = bases[rel.shift()];
  let name = rel.pop(); let cls = "ModuleScript";
  if (name.endsWith(".server.luau")) { cls = "Script"; name = name.slice(0, -12); }
  else if (name.endsWith(".client.luau")) { cls = "LocalScript"; name = name.slice(0, -12); }
  else name = name.slice(0, -5);
  return { folders: [base, ...rel], name, cls };
}

// Resolve StudioMCP.exe from the launcher batch file so Studio updates don't break this.
const bat = fs.readFileSync(path.join(process.env.LOCALAPPDATA, "Roblox", "mcp.bat"), "utf8");
const exe = bat.match(/"([^"]*StudioMCP\.exe)"/)[1];
const proc = spawn(exe, [], { stdio: ["pipe", "pipe", "inherit"] });
let buf = ""; const waiters = new Map(); let nextId = 1;
proc.stdout.on("data", d => { buf += d; let i; while ((i = buf.indexOf("\n")) >= 0) { const line = buf.slice(0, i).trim(); buf = buf.slice(i + 1); if (!line) continue; try { const m = JSON.parse(line); if (m.id && waiters.has(m.id)) { waiters.get(m.id)(m); waiters.delete(m.id); } } catch {} } });
function rpc(method, params) { const id = nextId++; proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n"); return new Promise(r => waiters.set(id, r)); }
const call = (name, args) => rpc("tools/call", { name, arguments: { studio_id: studioId, ...args } });

await rpc("initialize", { protocolVersion: "2024-11-05", capabilities: {}, clientInfo: { name: "studio-sync", version: "1" } });
proc.stdin.write(JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized" }) + "\n");

const lq = s => JSON.stringify(s); // JSON string literal is valid Luau for our content
let ok = 0, fail = 0;
for (const f of files) {
  const t = target(f);
  const src = fs.readFileSync(f, "utf8");
  // Chunk source to keep each request modest.
  // Long-bracket level one deeper than any "]===]" run inside the source.
  let n = 1; for (const m of src.matchAll(/\](=*)\]/g)) n = Math.max(n, m[1].length + 1);
  const eq = "=".repeat(n);
  const chunks = []; for (let i = 0; i < src.length; i += 60000) chunks.push(src.slice(i, i + 60000));
  const code = `
local parts = {${chunks.map(c => "([" + eq + "[" + c + "]" + eq + "])").join(",")}}
local parent = game
for _, seg in ipairs(string.split(${lq(t.folders.join("."))}, ".")) do
  local c = parent:FindFirstChild(seg)
  if not c then c = Instance.new("Folder"); c.Name = seg; c.Parent = parent end
  parent = c
end
local s = parent:FindFirstChild(${lq(t.name)})
if s and s.ClassName ~= ${lq(t.cls)} then s:Destroy(); s = nil end
if not s then s = Instance.new(${lq(t.cls)}); s.Name = ${lq(t.name)}; s.Parent = parent end
local src = table.concat(parts)
-- UpdateSourceAsync can hang under Team Create; fall back to a direct write.
local done = false
task.spawn(function()
  pcall(function() game:GetService("ScriptEditorService"):UpdateSourceAsync(s, function() return src end) end)
  done = true
end)
local t0 = os.clock()
while not done and os.clock() - t0 < 3 do task.wait() end
if s.Source ~= src then s.Source = src end
return s:GetFullName() .. " " .. #s.Source`;
  const res = await call("execute_luau", { code, datamodel_type: "Edit" });
  const text = JSON.stringify(res.result ?? res.error).slice(0, 1200);
  if (res.error || res.result?.isError) { fail++; console.log("FAIL", f, text); } else { ok++; console.log("ok  ", text); }
}
console.log(`done: ${ok} ok, ${fail} failed`);
proc.kill(); process.exit(fail ? 1 : 0);
