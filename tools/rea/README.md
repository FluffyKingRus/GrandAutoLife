# REA research tooling

Official source: https://github.com/morluto/rea . Pinned CLI: rea-agents@7.0.0 (MIT).
This repository hosts only an installation smoke test against its own tiny JavaScript fixture. No competitor APKs, proprietary assets, extracted code, private reports or credentials belong here. The Actions runner is temporary and does not connect a persistent MCP server to ChatGPT. For real research use an authorized target in a separate private environment; native / Android analysis requires a separately configured provider such as Ghidra or JADX.

Local Codex registration, from a trusted directory outside the analysis target:
```sh
npx -y rea-agents@7.0.0 setup --client codex --dry-run
npx -y rea-agents@7.0.0 setup --client codex
```
Review and approve the setup plan, restart Codex, and verify with `npx -y rea-agents@7.0.0 doctor --client codex --json`.
No automatic third-party file analysis, dynamic execution, or game publishing is configured.

## ElevenLabs
Official hosted connector: https://elevenlabs.io/mcp . Connect via ChatGPT plugin directory and OAuth, or use https://api.elevenlabs.io/v1/mcp-creative in a compatible remote MCP client. Do not commit credentials. Generate original audio only after account connection and cost/license review; record provenance and license of assets before game integration.
