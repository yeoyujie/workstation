// The short install URL. It redirects to the scripts on GitHub main and keeps no copy,
// so a merged change is live without redeploying the Worker.
const REPO = "https://github.com/yeoyujie/workstation";
const RAW = "https://raw.githubusercontent.com/yeoyujie/workstation/main";

const USAGE = `workstation installer

  macOS / Linux / WSL:  curl -fsSL https://<this host> | bash
  Windows PowerShell:   irm https://<this host> | iex

Explicit scripts: /install.sh and /install.ps1. Docs: ${REPO}
`;

function redirect(location: string, vary = false): Response {
  const headers = new Headers({ location });
  if (vary) headers.set("vary", "User-Agent");
  return new Response(null, { status: 302, headers });
}

// Windows PowerShell 5.1 sends "WindowsPowerShell/5.1...", PowerShell 7 sends "PowerShell/7...".
// Browsers send "Mozilla/..." without either; curl, wget and the rest get the shell script.
function scriptFor(userAgent: string): "install.ps1" | "install.sh" | null {
  if (/PowerShell\//i.test(userAgent)) return "install.ps1";
  if (userAgent.startsWith("Mozilla/")) return null;
  return "install.sh";
}

export default {
  fetch(request: Request): Response {
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response("method not allowed\n", { status: 405, headers: { allow: "GET, HEAD" } });
    }
    const { pathname } = new URL(request.url);
    if (pathname === "/install.sh" || pathname === "/install.ps1") return redirect(RAW + pathname);
    if (pathname === "/") {
      const script = scriptFor(request.headers.get("user-agent") ?? "");
      return redirect(script ? `${RAW}/${script}` : REPO, true);
    }
    return new Response(USAGE.replaceAll("<this host>", new URL(request.url).host), {
      status: 404,
      headers: { "content-type": "text/plain; charset=utf-8" },
    });
  },
};
