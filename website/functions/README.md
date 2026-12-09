# Cloudflare Pages Functions (future)

Placeholder for Pages Functions that will sit beside the Vite static build.

Planned routes (see `docs/blueprint/MASTER_BLUEPRINT.md` §5 and `docs/security.md`):

- OAuth login → Nakama session cookie (`HttpOnly; Secure; SameSite=Lax`)
- Gift-code redeem (`/api/redeem`) with Turnstile + rate limits
- Chatbot (`/api/chat`) behind session middleware + Durable Object quotas
- Account-deletion request relay

Keep secrets in Cloudflare bindings / Secrets Manager names only — never commit values here.
Middleware that gates authenticated APIs belongs in `functions/_middleware.ts` (or `.js`) once Phase 2b+ wires auth.
