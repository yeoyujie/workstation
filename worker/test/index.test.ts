import assert from "node:assert/strict";
import { test } from "node:test";
import worker from "../src/index.ts";

const RAW = "https://raw.githubusercontent.com/yeoyujie/workstation/main";
const get = (path: string, userAgent = "", method = "GET") =>
  worker.fetch(new Request(`https://workstation.example.workers.dev${path}`, { method, headers: { "user-agent": userAgent } }));

const cases: [string, string, string][] = [
  ["curl", "curl/8.5.0", `${RAW}/install.sh`],
  ["wget", "Wget/1.21.4", `${RAW}/install.sh`],
  ["no user agent", "", `${RAW}/install.sh`],
  ["Windows PowerShell 5.1", "Mozilla/5.0 (Windows NT; Windows NT 10.0; en-US) WindowsPowerShell/5.1.26100.2161", `${RAW}/install.ps1`],
  ["PowerShell 7", "Mozilla/5.0 (Windows NT 10.0; Microsoft Windows 10.0.26100; en-US) PowerShell/7.5.0", `${RAW}/install.ps1`],
  ["PowerShell 7 on macOS", "Mozilla/5.0 (Macintosh; Darwin 24.1.0; en-US) PowerShell/7.5.0", `${RAW}/install.ps1`],
  ["a browser", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0 Safari/537.36", "https://github.com/yeoyujie/workstation"],
];

for (const [who, userAgent, location] of cases) {
  test(`/ sends ${who} to ${location.split("/").pop()}`, () => {
    const res = get("/", userAgent);
    assert.equal(res.status, 302);
    assert.equal(res.headers.get("location"), location);
    assert.equal(res.headers.get("vary"), "User-Agent");
  });
}

for (const script of ["install.sh", "install.ps1"]) {
  test(`/${script} redirects to it whatever the user agent`, () => {
    const res = get(`/${script}`, "Mozilla/5.0 Chrome/131.0");
    assert.equal(res.status, 302);
    assert.equal(res.headers.get("location"), `${RAW}/${script}`);
  });
}

test("HEAD works like GET", () => {
  assert.equal(get("/", "curl/8.5.0", "HEAD").headers.get("location"), `${RAW}/install.sh`);
});

test("other methods are refused", () => {
  const res = get("/", "curl/8.5.0", "POST");
  assert.equal(res.status, 405);
  assert.equal(res.headers.get("allow"), "GET, HEAD");
});

test("an unknown path shows usage with this host", async () => {
  const res = get("/nope", "curl/8.5.0");
  assert.equal(res.status, 404);
  const body = await res.text();
  assert.match(body, /curl -fsSL https:\/\/workstation\.example\.workers\.dev \| bash/);
  assert.match(body, /irm https:\/\/workstation\.example\.workers\.dev \| iex/);
});
