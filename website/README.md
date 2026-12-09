# Website (sunscorch.com)

Phase 2+ after approval. **React (Vite + TypeScript)** on Cloudflare Pages + Pages Functions. Motion stack aims at Cobble-level fluidity: **Lenis** smooth scroll synced to the GSAP ticker, **ScrollTrigger** scrubbed beat reveals, magnetic CTAs, and a lazy three.js hero that eases with scroll. The Cobble site (`gamehost-platform/website`) is animation direction only, not a template. Own Sunscorch look (copper, sand, amber). Self-hosted fonts (`Syne` + `Manrope`). `prefers-reduced-motion` disables Lenis, scrub timelines, and the 3D hero. Design: `docs/blueprint/MASTER_BLUEPRINT.md` §5.

**Figma:** editable marketing frames live at [Sunscorch Website](https://www.figma.com/design/Gen9ukE9wlRcaOmrWLruTo) (tokens + `Desktop / Home`, plus an html-to-design capture reference).

## Local

```bash
cd website
npm install
npm run dev      # http://localhost:5173
npm run build    # dist/ for Cloudflare Pages
npm run preview
```

Stub routes today: `/`, `/review` (4 design versions), `/redeem`, `/account/delete` (alias `/delete-account`). Theme query: `/?theme=heat-night|glass-noon|oasis-ink|storm-front`. Future Pages Functions live under `functions/` (see that README).

Behind login (Pages Function middleware): player hub, chatbot (Workers AI, quotas). Staff pages behind Cloudflare Access. Details: `docs/blueprint/MASTER_BLUEPRINT.md` §5 and `docs/security.md` §6.
