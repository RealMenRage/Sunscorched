# Website (sunscorch.com)

Phase 2+ after approval. **React (Vite + TypeScript)** on Cloudflare Pages + Pages Functions. GSAP + ScrollTrigger (`@gsap/react`) and three.js (`@react-three/fiber`, lazy-loaded) give a Cobble-like animation feel; the Cobble site (`gamehost-platform/website`) is a direction only, not a template. Own Sunscorch game look (copper, sand, amber). Strict `'self'` CSP with bundled assets, self-hosted fonts, reduced-motion support. Design: `docs/blueprint/MASTER_BLUEPRINT.md` §5.

Behind login (Pages Function middleware): player hub, chatbot (Workers AI, quotas). Staff pages behind Cloudflare Access. Details: `docs/blueprint/MASTER_BLUEPRINT.md` §5 and `docs/security.md` §6.
