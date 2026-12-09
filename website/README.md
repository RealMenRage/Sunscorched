# Website (sunscorch.com)

React 19 + TypeScript, built with Vite. GSAP + ScrollTrigger (`@gsap/react`) for scroll-telling, three.js via `@react-three/fiber` for the 3D amber cell (lazy chunk). Deploy target: Cloudflare Pages (not set up yet; it comes through `infra/terraform`). Plan: `docs/plans/website.md`. Design context: `docs/blueprint/MASTER_BLUEPRINT.md` §5.

```bash
cd website
npm ci
npm run dev        # http://localhost:5173
npm run build      # tsc + vite build into dist/
npm run preview    # serve dist/ on http://localhost:4173
```

## Pages

| URL | Entry | What |
|---|---|---|
| `/` | `index.html` → `src/main.tsx` | Marketing home |
| `/shop` | `shop.html` → `src/shop.tsx` | Web shop **UI shell**: sign-in, character picker, catalog, checkout are mocked (demo banner on the page). Real flow and payment provider: `docs/plans/store-iap.md` |

Theme: "Hazard Tape" (style A), picked by Nimish on 2026-12-09 from four variants (the other three are in git history, commit d73e3df).

## Where things live

- `src/content/site.ts`: all copy. Run `python3 scripts/check_banned_terms.py` after edits.
- `src/styles/base.css`: layout; `src/styles/theme.css`: colours, shadows, signature decoration; `src/styles/shop.css`: shop page.
- `src/content/shop.ts`: shop copy and the MOCK catalog (real catalog comes from `backend/config/balance/store.json` via the API).
- `src/lib/motion.tsx`: reduced motion + "Pause motion" (WCAG 2.2.2). All animation respects it.
- `public/_headers`: CSP (`'self'` only) and security headers for Cloudflare Pages.
- `THIRD_PARTY_NOTICES.md`: MIT notice for the Huggo Tape Template and font licences.

Later (own issues): router + pre-rendered pages, login (Apple/Google to Nakama session) in Pages Functions, chatbot behind login (Workers AI, quotas), redeem portal, account deletion.
