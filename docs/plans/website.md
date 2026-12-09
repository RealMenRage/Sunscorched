# Plan: website (sunscorch.com marketing home)
Status: draft   Owner: Claude (Opus)   Approved by: (pending, Nimish)

Issue: #17 (backlog #37). Scope of this plan: the public marketing home page and the site skeleton. Login, player hub, chatbot, redeem and account deletion are later issues (#38-#40) and get their own sections here when they start.

## Goal and done criteria

> Update 2026-12-09: Nimish picked style **A "Hazard Tape"** of four variants; the others were removed. A `/shop` page (web shop UI shell, mocked) was added; its real flow is planned in `docs/plans/store-iap.md`.

Build the Sunscorch home page the same way the Cobble Server site was built: take the loud, playful scroll-telling style and the motion/3D techniques of the **Huggo Tape Template by Kedhareswer Naidu (MIT)**, re-theme everything to Sunscorch, keep none of the template's content, and write our own look on top.

Done when:
- `website/` is a React 19 + TypeScript app built with Vite; `npm run build` passes with no type errors.
- Home page has: header, hero (letter-pop wordmark, heat-haze sky, 3D amber cell), hazard-tape marquee, "Run, build, conquer" scroll story with a rig-track path, Glass Flats field notes, four guilds with counter wheel, threats, pre-registration call to action, footer.
- Works with reduced motion, with a "Pause motion" control (WCAG 2.2.2), with WebGL missing (SVG fallback), and on a 360 px wide phone.
- No third-party requests: fonts self-hosted (npm `@fontsource`), all assets bundled, strict CSP in `public/_headers`.
- `python3 scripts/check_banned_terms.py` passes. MIT notice for the template kept in `website/THIRD_PARTY_NOTICES.md` and in source headers of adapted files.
- Nothing is deployed and no cloud resource is created.

## Context

- Decision D3 (`STATUS.md`, `docs/decisions.md`): React (Vite + TS) + GSAP + three.js on Cloudflare Pages.
- `docs/blueprint/MASTER_BLUEPRINT.md` §5 (website), `docs/security.md` §6 (CSP, login later).
- Reference: Cobble site in `gamehost-platform/website` (`assets/theme.css` "Variation I", `assets/home.js`, commits 5269bd8, 0d9b7eb). That site is static HTML; here the same techniques are ported to React components.
- World and names: `docs/gdd/01-world-and-ip.md`. Approved renames: Rigrunners, Zenith Citadel.

## What we take from the template (via the Cobble adaptation) and what is ours

| Taken (technique) | Sunscorch version (ours) |
|---|---|
| Giant display wordmark, per-letter "pop" intro (squash and stretch, back-out easing), elastic wobble on hover | "SUN / SCORCH" in Big Shoulders Display, second row outlined in ink |
| Chunky ink borders with hard offset shadows, pill buttons that press in | Burnt-umber ink on sun-bleached sand paper; copper and amber buttons |
| Pinned cards | Riveted copper plates (four corner rivets), hazard-stripe headers |
| Wavy ribbon marquee on an SVG `textPath`, speed boosted by scroll velocity, unrolls with a clip-path scrub | Hazard-tape ribbon (amber and ink chevrons) |
| Scroll-scrubbed path that draws itself with an object riding along it | Twin-tread rig track drawn across the "run, build, conquer" story, a dust-rig icon rides it |
| Drag-to-rotate 3D block that drops in with a bounce and squash | Low-poly glowing **amber cell** crystal on a glass slab (react-three-fiber, lazy-loaded) |
| Handwritten notes | "Field notes" in Permanent Marker on taped scraps |

Own additions: heat-haze shimmer over the hero sky (CSS only), rotating guild counter wheel scrubbed by scroll, threat "wanted" stickers that pop in, sun-disc rings.

## Design

### Stack and layout

```
website/
  index.html, vite.config.ts, tsconfig*.json, package.json
  public/_headers            # CSP and security headers for Cloudflare Pages
  public/favicon.svg
  src/main.tsx, src/App.tsx
  src/styles/theme.css       # all tokens and component styles (swap the look by replacing this file)
  src/lib/motion.ts          # reduced-motion + "pause motion" state (hook + context)
  src/components/*.tsx       # Header, Hero, AmberCell (lazy), Ribbon, RunStory, FieldNotes, Guilds, Threats, Signup, Footer
  src/content/site.ts        # all copy in one place (no copy in components)
  THIRD_PARTY_NOTICES.md
```

- Dependencies: `react`, `react-dom`, `gsap` (+ ScrollTrigger), `@gsap/react` (`useGSAP` for cleanup), `three`, `@react-three/fiber`, `@fontsource/*`. No drei (keeps the bundle small). No router yet: one page; React Router arrives with the second page.
- The 3D cell is a separate chunk loaded with `React.lazy` after first paint, only if WebGL exists; otherwise an inline SVG crystal stays.
- Rendering loop: `frameloop="demand"` when motion is paused; canvas stops when off-screen (IntersectionObserver) or the tab is hidden.

### Motion rules

- `prefers-reduced-motion: reduce` or "Pause motion" (stored in `localStorage`) disables GSAP timelines, the marquee and auto-rotation. Content is fully visible with no animation (GSAP only animates *from* hidden states after it boots).
- All ScrollTriggers are created inside `useGSAP` scopes so React unmounts clean them up.

### Security

- CSP: `default-src 'self'; img-src 'self' data:; style-src 'self'; script-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'self'; form-action 'self'`. React and GSAP set styles through the CSSOM, which `style-src 'self'` allows.
- No forms post anywhere yet. Pre-registration shows store "coming soon" badges; the email list waits for the login/backend work so we do not collect personal data without a privacy policy.

### SEO (follow-up)

The page renders client-side. Pre-rendering marketing pages (blueprint §5) lands with the router issue; until then `index.html` carries the title, description, Open Graph tags and a `<noscript>` summary.

## Task split

| Task | Tier | Notes |
|---|---|---|
| This plan, theme tokens, hero, motion system, 3D cell | [O] | Look and motion are judgment calls |
| Remaining sections from the content file | [O] | Small enough to do in the same pass (playbook: below delegation threshold) |
| Screenshot check (desktop, phone, reduced motion) | [O] | Playwright, local only |
| Later: router + pre-render, store badges with real links | [S] | After this is approved |

## Test plan

- `npm run build` (tsc + vite) passes.
- Playwright screenshots at 1440x900 and 390x844, plus a reduced-motion run, checked by eye; console has no errors.
- `python3 scripts/check_banned_terms.py` passes.

## Rollout and rollback

Draft PR only. Cloudflare Pages project and DNS come later through `infra/terraform` (CLAUDE.md hard rule 2). Rollback = revert the PR.

## Open questions

1. Template licence text: the original `LICENSE` file from the 2026-11-16 download is not in either repo. `THIRD_PARTY_NOTICES.md` uses the standard MIT text with "Copyright (c) Kedhareswer Naidu"; replace it with the exact file (year and holder line) from the download.
2. Pre-registration: store links and an email list need the store pages and a privacy policy first. OK to keep "coming soon" until then?
