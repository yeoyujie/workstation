import { defineConfig } from "cf/config";

export default defineConfig({
  worker: {
    name: "workstation",
    entrypoint: "./src/index.ts",
    compatibilityDate: "2026-12-20",
    workersDev: true,
    observability: { enabled: true, traces: { enabled: true } },
  },
});
