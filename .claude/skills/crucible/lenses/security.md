# Lens: security

**gstack source:** `gstack/cso/SKILL.md` (Chief Security Officer mode — infrastructure-first
security audit: secrets archaeology, dependency supply chain, CI/CD security, LLM/AI
security, OWASP Top 10, STRIDE threat modeling, active verification.)

Apply when the task touches authentication/authorization, secrets/credentials, untrusted
input, money or PII, external dependencies, CI/CD, or LLM trust boundaries — or whenever
the user puts `security` in FOCUS.

## Candidate checks (decompose to the ones the task actually implicates)

| candidate assertion | method (self-contained, no gstack) | tier |
|---|---|---|
| No secrets/keys/tokens are committed in the diff or history. | grep the diff and tree for high-entropy strings and known key patterns; run a secrets scanner (`gitleaks`/`trufflehog`) if available | executable / inspection |
| Dependencies have no known critical/high CVEs. | run the project auditor: `npm audit` / `pip-audit` / `cargo audit` / `osv-scanner` | executable |
| Every new/changed endpoint enforces authn + authz for its resource. | inspect each route handler; assert an auth check precedes any data access; add a test that an unauthorized caller gets 401/403 | inspection / executable |
| User input crossing a trust boundary is validated and parameterized (no SQL/command/path injection). | grep for string-built queries/shell calls; confirm parameterized queries and allowlisted paths; add an injection test case | inspection / executable |
| Output crossing into HTML/templates is escaped (no XSS). | inspect render paths for unescaped interpolation; test a `<script>` payload renders inert | inspection / executable |
| Secrets are read from env/secret store, not hardcoded; not logged. | grep config + logging for literal credentials and for logging of secret-named fields | inspection |
| Transport is encrypted and auth tokens are scoped/expiring. | confirm TLS enforced; inspect token TTL/scope config | inspection |
| LLM/tool inputs treat model output as untrusted (no unsanitized exec of model output). | inspect any place model output drives a tool call/shell/SQL; confirm validation | inspection / review |

## When no executable evidence exists

Emit a named tier-3 reviewer: *"A security reviewer doing a fresh-eyes STRIDE pass on the
changed surface — hunting missing authz, injection sinks, secret leakage, and unsafe trust
of untrusted/model input. Restate each threat and try to exploit it; default to FAIL if a
boundary is unproven."*
