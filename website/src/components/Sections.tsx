// Field notes (world), guilds with counter wheel, threats, sign-up, header, footer, style picker.
import { useRef, useState } from 'react';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { useGSAP } from '@gsap/react';
import { nav, flats, guilds, threats, signup, footer } from '../content/site';
import { useMotion } from '../lib/motion';
import { variants, type VariantId } from '../lib/variants';
import { Plate } from './Plate';

gsap.registerPlugin(ScrollTrigger);

export function Header() {
  return (
    <header className="top">
      <div className="top-in">
        <a className="brand" href="#top" aria-label="Sunscorch home">
          <svg className="brand-mark" viewBox="0 0 64 64" aria-hidden="true">
            <circle cx="32" cy="30" r="22" className="bm-sun" />
            <path d="M4 40h56M10 48h44M18 56h28" className="bm-lines" />
          </svg>
          <span>Sunscorch</span>
        </a>
        <nav className="links" aria-label="Sections">
          {nav.map((n) => <a key={n.href} href={n.href}>{n.label}</a>)}
        </nav>
        <a className="btn sm" href="#signup">Launch news</a>
      </div>
    </header>
  );
}

export function FieldNotes() {
  const scope = useRef<HTMLElement>(null);
  const { still } = useMotion();
  useGSAP(() => {
    if (still) return;
    gsap.from('.scrap', { y: 40, rotate: (i) => (i % 2 ? 14 : -14), opacity: 0, duration: 0.6, ease: 'back.out(2)', stagger: 0.12, scrollTrigger: { trigger: '.scraps', start: 'top 80%' } });
    gsap.to('.flats-art .shimmer', { xPercent: 120, duration: 3.5, ease: 'none', repeat: -1 });
  }, { scope, dependencies: [still] });

  return (
    <section id="flats" className="sec s-flats" ref={scope} aria-labelledby="flats-h">
      <div className="wrap two">
        <div>
          <span className="kicker">{flats.kicker}</span>
          <h2 id="flats-h">{flats.title}</h2>
          <p className="sec-sub">{flats.body}</p>
        </div>
        <div className="flats-side">
          <div className="flats-art" aria-hidden="true">
            <svg viewBox="0 0 400 240">
              <path d="M0 150 L60 120 L110 140 L170 96 L240 130 L300 104 L400 136 V240 H0Z" className="fa-canyon" />
              <path d="M0 176 H400 V240 H0Z" className="fa-glass" />
              <path d="M40 200 l30 -10 l30 10 l-30 10z M220 214 l22 -7 l22 7 l-22 7z M320 196 l26 -8 l26 8 l-26 8z" className="fa-glint" />
              <g className="fa-condenser"><rect x="250" y="60" width="26" height="76" rx="4" /><path d="M244 60 h38 M263 40 v20" /><circle cx="263" cy="98" r="7" /></g>
            </svg>
            <span className="shimmer" />
          </div>
          <ul className="scraps">
            {flats.notes.map((n) => (
              <li key={n.text} className="scrap" style={{ ['--tilt' as string]: `${n.tilt}deg` }}>{n.text}</li>
            ))}
          </ul>
        </div>
      </div>
    </section>
  );
}

export function Guilds() {
  const scope = useRef<HTMLElement>(null);
  const { still } = useMotion();
  useGSAP(() => {
    if (still) return;
    gsap.to('.wheel-spin', { rotate: 360, ease: 'none', transformOrigin: '50% 50%', scrollTrigger: { trigger: scope.current, start: 'top bottom', end: 'bottom top', scrub: 0.8 } });
    gsap.from('.guild-grid .plate', { y: 60, opacity: 0, rotate: (i) => [-3, 2, -2, 3][i % 4], duration: 0.6, ease: 'back.out(1.7)', stagger: 0.1, scrollTrigger: { trigger: '.guild-grid', start: 'top 80%' } });
  }, { scope, dependencies: [still] });

  const n = guilds.list.length;
  const pos = guilds.list.map((_, i) => {
    const a = (i / n) * Math.PI * 2 - Math.PI / 2;
    return { x: 120 + Math.cos(a) * 80, y: 120 + Math.sin(a) * 80 };
  });

  return (
    <section id="guilds" className="sec s-guilds" ref={scope} aria-labelledby="guilds-h">
      <div className="wrap">
        <div className="guilds-head">
          <header className="sec-head">
            <span className="kicker">{guilds.kicker}</span>
            <h2 id="guilds-h">{guilds.title}</h2>
            <p className="sec-sub">{guilds.sub}</p>
          </header>
          <svg className="wheel" viewBox="0 0 240 240" role="img" aria-label="Counter wheel: Union beats Ironworks, Ironworks beats Wardens, Wardens beat Vipers, Vipers beat Union.">
            <g className="wheel-spin">
              <circle cx="120" cy="120" r="80" className="wheel-ring" />
              {pos.map((p, i) => {
                const q = pos[(i + 1) % n];
                const mx = (p.x + q.x) / 2 + (120 - (p.x + q.x) / 2) * -0.35;
                const my = (p.y + q.y) / 2 + (120 - (p.y + q.y) / 2) * -0.35;
                return <path key={`a${i}`} d={`M${p.x} ${p.y} Q${mx} ${my} ${q.x} ${q.y}`} className="wheel-arrow" markerEnd="url(#arrowhead)" />;
              })}
              {guilds.list.map((g, i) => (
                <g key={g.name} className={`wheel-node c-${g.color}`} transform={`translate(${pos[i].x} ${pos[i].y})`}>
                  <circle r="31" />
                  <text dy="4" textAnchor="middle">{g.short}</text>
                </g>
              ))}
            </g>
            <defs>
              <marker id="arrowhead" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse">
                <path d="M0 0 L10 5 L0 10z" className="wheel-head" />
              </marker>
            </defs>
          </svg>
        </div>
        <div className="guild-grid">
          {guilds.list.map((g) => (
            <Plate key={g.name} color={g.color} tag={g.perk} title={g.name}>
              <p>{g.role}</p>
              <p className="beats">Beats <strong>{g.beats}</strong></p>
            </Plate>
          ))}
        </div>
      </div>
    </section>
  );
}

export function Threats() {
  const scope = useRef<HTMLElement>(null);
  const { still } = useMotion();
  useGSAP(() => {
    if (still) return;
    ScrollTrigger.batch('.sticker', {
      start: 'top 85%',
      onEnter: (els) => gsap.from(els, { scale: 0.4, rotate: () => gsap.utils.random(-14, 14), opacity: 0, duration: 0.55, ease: 'back.out(2.4)', stagger: 0.1 }),
      once: true,
    });
  }, { scope, dependencies: [still] });

  return (
    <section id="threats" className="sec s-threats" ref={scope} aria-labelledby="threats-h">
      <div className="wrap">
        <header className="sec-head">
          <span className="kicker">{threats.kicker}</span>
          <h2 id="threats-h">{threats.title}</h2>
        </header>
        <ul className="stickers">
          {threats.list.map((t, i) => (
            <li key={t.name} className={`sticker s-${i}`}>
              <span className="st-level">{t.level}</span>
              <h3>{t.name}</h3>
              <p>{t.body}</p>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}

export function Signup() {
  return (
    <section id="signup" className="sec s-cta" aria-labelledby="cta-h">
      <div className="wrap cta-box">
        <span className="kicker">{signup.kicker}</span>
        <h2 id="cta-h">{signup.title}</h2>
        <p className="sec-sub">{signup.body}</p>
        <ul className="badges">
          {signup.badges.map((b) => <li key={b} className="badge">{b}</li>)}
        </ul>
      </div>
    </section>
  );
}

export function Footer() {
  const { paused, reduced, togglePause } = useMotion();
  return (
    <footer className="foot">
      <div className="wrap foot-in">
        <div>
          <p className="foot-brand">Sunscorch</p>
          <p>{footer.tagline}</p>
        </div>
        <div className="foot-r">
          <button type="button" className="btn alt sm" onClick={togglePause} aria-pressed={paused} disabled={reduced}>
            {reduced ? 'Motion reduced (system)' : paused ? 'Play motion' : 'Pause motion'}
          </button>
          <p className="credit small">
            {footer.credit} <a href={footer.creditHref} rel="noopener">kedhar.pages.dev</a>
          </p>
          <p className="small">© {new Date().getFullYear()} Sunscorch. All rights reserved.</p>
        </div>
      </div>
    </footer>
  );
}

export function StylePicker({ current, onPick }: { current: VariantId; onPick: (v: VariantId) => void }) {
  const [open, setOpen] = useState(false);
  const cur = variants.find((v) => v.id === current)!;
  return (
    <aside className={`picker${open ? ' open' : ''}`} aria-label="Style picker (review only)">
      <button type="button" className="picker-toggle" onClick={() => setOpen((o) => !o)} aria-expanded={open}>
        Style {cur.id.toUpperCase()}: {cur.name}
      </button>
      {open && (
        <div className="picker-body">
          <ul>
            {variants.map((v) => (
              <li key={v.id}>
                <button type="button" onClick={() => onPick(v.id)} aria-pressed={v.id === current}>
                  <strong>{v.id.toUpperCase()} · {v.name}</strong>
                  <span>{v.blurb}</span>
                </button>
              </li>
            ))}
          </ul>
        </div>
      )}
    </aside>
  );
}
