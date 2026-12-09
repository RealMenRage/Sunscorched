// Hero: letter-pop wordmark, per-variant backdrop, 3D amber cell.
// Portions adapted from Huggo Tape Template by Kedhareswer Naidu (MIT License). https://kedhar.pages.dev
import { lazy, Suspense, useEffect, useRef, useState } from 'react';
import gsap from 'gsap';
import { useGSAP } from '@gsap/react';
import { hero } from '../content/site';
import { useMotion, hasWebGL } from '../lib/motion';
import { Backdrop } from './Backdrops';
import { CellFallback } from './CellFallback';

const AmberCell = lazy(() => import('./AmberCell'));

// Colours handed to three.js (WebGL materials cannot read CSS variables). Keep in sync with theme.css.
const CELL = { core: '#ffb21f', glow: '#ff7a1a', slab: '#bfe6e0', edge: '#2a1608', light: '#fff2d6' };

export function Hero() {
  const scope = useRef<HTMLElement>(null);
  const { still } = useMotion();
  const [gl, setGl] = useState(false);
  const [dropKey, setDropKey] = useState(0);

  useEffect(() => { setGl(hasWebGL()); }, []);

  useGSAP(() => {
    if (still) return;
    const tl = gsap.timeline();
    tl.from('.lead-in', { y: 24, opacity: 0, duration: 0.5, ease: 'power2.out' }, 0)
      .from('.eyebrow', { y: 16, opacity: 0, duration: 0.4 }, 0)
      .from('.wordmark .l', {
        scaleY: 1.8, scaleX: 0.55, yPercent: -150, opacity: 0, transformOrigin: '50% 100%',
        duration: 0.65, ease: 'back.out(2.2)', stagger: 0.07,
      }, 0.1)
      .from('.hero-sub, .cta-row, .proof > div', { y: 22, opacity: 0, duration: 0.55, ease: 'power2.out', stagger: 0.07 }, 0.55)
      .call(() => setDropKey((k) => k + 1), [], 0.25);

    // Elastic wobble per letter on hover (fine pointers only).
    const mark = scope.current?.querySelector('.wordmark');
    if (!mark || !window.matchMedia('(pointer: fine)').matches) return;
    const over = (e: Event) => {
      const el = (e.target as HTMLElement).closest?.('.l');
      if (!el || tl.isActive()) return;
      gsap.fromTo(el, { scaleX: 1.25, scaleY: 0.72 }, { scaleX: 1, scaleY: 1, duration: 0.8, ease: 'elastic.out(1,.28)', overwrite: 'auto' });
    };
    mark.addEventListener('pointerover', over);
    return () => mark.removeEventListener('pointerover', over);
  }, { scope, dependencies: [still] });

  return (
    <section className="hero" ref={scope} aria-labelledby="hero-h">
      <Backdrop />
      <div className="haze" aria-hidden="true" />
      <div className="wrap hero-grid">
        <div className="hero-copy">
          <span className="eyebrow">{hero.eyebrow}</span>
          <p className="lead-in">{hero.leadIn}</p>
          <h1 className="wordmark" id="hero-h" aria-label="Sunscorch">
            {hero.rows.map((row, r) => (
              <span className={`row row-${r}`} key={row} aria-hidden="true">
                {row.split('').map((ch, i) => (
                  <span className={`l${r === 1 ? ' o' : ''}`} key={i}>{ch}</span>
                ))}
              </span>
            ))}
          </h1>
          <p className="hero-sub">{hero.sub}</p>
          <div className="cta-row">
            <a className="btn" href={hero.primary.href}>{hero.primary.label}</a>
            <a className="btn alt" href={hero.secondary.href}>{hero.secondary.label}</a>
          </div>
          <dl className="proof">
            {hero.proof.map((p) => (
              <div key={p.v}><dt className="num">{p.k}</dt><dd>{p.v}</dd></div>
            ))}
          </dl>
        </div>
        <div className="hero-art">
          <div className="cell-stage">
            {gl ? (
              <Suspense fallback={<CellFallback />}>
                <AmberCell colors={CELL} dropKey={dropKey} still={still} />
              </Suspense>
            ) : (
              <CellFallback />
            )}
          </div>
          {gl && <p className="cell-hint">{hero.cellHint}</p>}
        </div>
      </div>
    </section>
  );
}
