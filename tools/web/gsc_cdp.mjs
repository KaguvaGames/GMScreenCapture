// Runs the GMScreenCapture HTML5 export in headless Edge and collects the console.
//   node tools/web/gsc_cdp.mjs <url> <outdir> <plan.json>
// plan.json: {"timeout": ms, "steps": [...]}. Steps:
//   {"wait": ms}   {"eval": "js"}: result to console.txt   {"click": [x, y]}   {"shot": "name"}: screenshot -> name.png
//   {"until": "text", "timeout": ms}        wait until a console line contains text
// The page asks for the rest itself, with console lines: "GSC: press " gets a real key press (a browser's dialog needs one),
// "GSC: close the tab " closes the test pattern's tab. That tab (pattern.html) is the only one the browser is told to pick
// GSC_GPU=1: with the real graphics card, where the software one is too slow.
// Writes <outdir>/console.txt. Based on GameNetworkingSockets/tools/html5_check/cdp.mjs.
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";

const [url, out, planFile] = process.argv.slice(2);
const plan = JSON.parse(fs.readFileSync(planFile, "utf8"));
fs.mkdirSync(out, { recursive: true });
const port = 9340 + Math.floor(Math.random() * 50);
const profile = path.join(out, "profile_" + Date.now());
const edge = spawn("C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe", [
  "--headless=new", `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`, "--no-first-run",
  "--auto-select-tab-capture-source-by-title=GMScreenCapture pattern", ...(process.env.GSC_GPU ? ["--use-angle=d3d11", "--ignore-gpu-blocklist", "--enable-gpu"] : ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]), "--mute-audio", "--force-device-scale-factor=1", "--window-size=1280,720", "about:blank"],
  { stdio: "ignore" });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const logs = [];
// never leave a headless Edge behind
setTimeout(() => { logs.push("[timeout] whole run"); fs.writeFileSync(path.join(out, "console.txt"), logs.join(String.fromCharCode(10))); edge.kill(); process.exit(1); }, plan.timeout || 150000);
let target;
for (let i = 0; i < 50 && !target; i++) {
  await sleep(200);
  try { target = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find((t) => t.type === "page"); } catch {}
}
const ws = new WebSocket(target.webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener("open", r));
let id = 0; const pending = new Map();
ws.addEventListener("message", (m) => {
  const msg = JSON.parse(m.data);
  if (msg.id && pending.has(msg.id)) { pending.get(msg.id)(msg); pending.delete(msg.id); }
  if (msg.method === "Runtime.consoleAPICalled") {
    const line = msg.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
    logs.push(`[${msg.params.type}] ` + line);
    if (line.includes("GSC: press ")) press();
    if (line.includes("GSC: close the tab ")) send("Target.closeTarget", { targetId: pattern });
  }
  if (msg.method === "Runtime.exceptionThrown")
    logs.push("[exception] " + (msg.params.exceptionDetails.exception?.description || msg.params.exceptionDetails.text));
});
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });
const press = async () => {
  await sleep(200);
  await send("Page.bringToFront");
  await send("Input.dispatchKeyEvent", { type: "keyUp", key: "a", code: "KeyA", windowsVirtualKeyCode: 65 });  // an earlier one may have gone to another tab
  await sleep(120);
  for (const type of ["rawKeyDown", "keyUp"]) { await send("Input.dispatchKeyEvent", { type, key: "a", code: "KeyA", windowsVirtualKeyCode: 65 }); await sleep(120); }
};
const mouse = async (type, x, y) => send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });

async function run(steps) {
  for (const s of steps) {
    if (s.wait) await sleep(s.wait);
    if (s.eval) {
      const r = await send("Runtime.evaluate", { expression: s.eval, awaitPromise: true, returnByValue: true });
      logs.push("[eval] " + JSON.stringify(r.result?.result?.value ?? r.result?.exceptionDetails?.text));
    }
    if (s.click) { await mouse("mouseMoved", ...s.click); await sleep(50); await mouse("mousePressed", ...s.click); await sleep(400); await mouse("mouseReleased", ...s.click); }
    if (s.until) {
      const t0 = Date.now();
      while (!logs.some((l) => l.includes(s.until)) && Date.now() - t0 < (s.timeout || 60000)) await sleep(250);
      if (!logs.some((l) => l.includes(s.until))) logs.push(`[timeout] waiting for "${s.until}"`);
    }
    if (s.shot) {
      const at = await send("Runtime.evaluate", { expression: "(() => { const r = document.querySelector('canvas').getBoundingClientRect(); return { x: r.x, y: r.y, width: r.width, height: r.height, scale: 1 }; })()", returnByValue: true });
      const r = await send("Page.captureScreenshot", { format: "png", clip: at.result.result.value });
      if (r.result?.data) fs.writeFileSync(path.join(out, s.shot + ".png"), Buffer.from(r.result.data, "base64"));
    }
  }
}

await send("Runtime.enable"); await send("Page.enable");
await send("Emulation.setFocusEmulationEnabled", { enabled: true });
await send("Emulation.setDeviceMetricsOverride", { width: 1320, height: 760, deviceScaleFactor: 1, mobile: false });
const pattern = (await send("Target.createTarget", { url: new URL("/pattern.html", url).href, newWindow: true, background: true })).result.targetId;
await sleep(1500);
await send("Page.bringToFront");
// the graphics process may need a moment, and a game that finds no WebGL gives up at once
for (let i = 0; i < 40; i++) {
  const r = await send("Runtime.evaluate", { expression: "(() => { const g = document.createElement('canvas').getContext('webgl2'); return g ? g.getParameter(g.VERSION) : ''; })()", returnByValue: true });
  if (r.result?.result?.value) break;
  if (i === 39) logs.push("[timeout] no WebGL in this browser");
  await sleep(500);
}
await send("Page.navigate", { url });
await run(plan.steps || []);
fs.writeFileSync(path.join(out, "console.txt"), logs.join("\n") + "\n");
const closed = new Promise((r) => edge.once("exit", r));
send("Browser.close");  // the whole browser, not only its first process
await Promise.race([closed, sleep(8000)]);
edge.kill();
process.exit(0);
