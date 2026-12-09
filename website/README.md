# Website (sunscorch.com)

React 19 + TypeScript, built with Vite. GSAP + ScrollTrigger (`@gsap/react`) for scroll-telling, three.js via `@react-three/fiber` for the 3D amber cell (lazy chunk). Deploy target: Cloudflare Pages (not set up yet; it comes through `infra/terraform`). Plan: `docs/plans/website.md`. Design context: `docs/blueprint/MASTER_BLUEPRINT.md` §5.

```bash
cd website
npm ci
npm run dev        # http://localhost:5173
npm run build      # tsc + vite build into dist/
npm run preview    # serve dist/ on http://localhost:4173
```

## Style variants (review)

The home page ships in four looks so we can pick one. Same content, same motion, different theme:

| `?v=` | Name | Look |
|---|---|---|
| `a` | Hazard Tape | Loud and playful: sand, ink borders, hard shadows, riveted plates (closest to the Cobble feel) |
| `b` | Night Convoy | Dark desert night, glowing amber, teal patina |
| `c` | Field Manual | Survey-map paper, contour lines, stencil type, stamps |
| `d` | Heat Mirage | 70s sunset poster: stripe sun, warm gradients, rounded shapes |

The picker button (bottom left) switches between them. Once one is chosen, delete the other `src/styles/variant-*.css` files, the unused backdrops in `src/components/Backdrops.tsx`, the `StylePicker`, and fold the chosen tokens into `src/styles/base.css`.

## Where things live

- `src/content/site.ts`: all copy. Run `python3 scripts/check_banned_terms.py` after edits.
- `src/styles/base.css`: layout; every colour, font, border and shadow is a variable set by the active variant.
- `src/lib/motion.tsx`: reduced motion + "Pause motion" (WCAG 2.2.2). All animation respects it.
- `public/_headers`: CSP (`'self'` only) and security headers for Cloudflare Pages.
- `THIRD_PARTY_NOTICES.md`: MIT notice for the Huggo Tape Template and font licences.

Later (own issues): router + pre-rendered pages, login (Apple/Google to Nakama session) in Pages Functions, chatbot behind login (Workers AI, quotas), redeem portal, account deletion.
