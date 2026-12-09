// "Run. Build. Conquer." A twin-tread rig track draws itself down the section as you scroll,
// and a dust-rig rides the tip of it. Path-follow technique adapted from the Cobble site
// (portions from Huggo Tape Template by Kedhareswer Naidu, MIT License).
import { useRef } from 'react';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { useGSAP } from '@gsap/react';
import { runStory } from '../content/site';
import { useMotion } from '../lib/motion';
import { Plate } from './Plate';

gsap.registerPlugin(ScrollTrigger);

const TRACK = 'M50 0 C50 80 82 120 82 200 S20 330 18 420 S80 560 82 640 S30 790 50 1000';

function Rig() {
  return (
    <svg viewBox="0 0 80 64" aria-hidden="true">
      <rect x="6" y="40" width="68" height="16" rx="8" className="rig-tread" />
      <circle cx="16" cy="48" r="5" className="rig-wheel" /><circle cx="40" cy="48" r="5" className="rig-wheel" /><circle cx="64" cy="48" r="5" className="rig-wheel" />
      <path d="M12 40 V24 L26 14 H54 L68 26 V40Z" className="rig-body" />
      <path d="M30 14 L40 0 L42 14" className="rig-sail" />
      <rect x="44" y="20" width="16" height="9" rx="2" className="rig-window" />
      <circle cx="22" cy="30" r="4" className="rig-cell" />
    </svg>
  );
}

export function RunStory() {
  const scope = useRef<HTMLElement>(null);
  const { still } = useMotion();

  useGSAP(() => {
    const run = scope.current!.querySelector<HTMLElement>('.story')!;
    const path = scope.current!.querySelector<SVGPathElement>('.track-path')!;
    const clip = scope.current!.querySelector<SVGRectElement>('.track-clip rect')!;
    const rider = scope.current!.querySelector<HTMLElement>('.rider')!;
    if (still) { clip.setAttribute('height', '1000'); rider.style.opacity = '0'; return; }
    const len = path.getTotalLength();
    const pp = { p: 0 };
    const draw = () => {
      const at = len * pp.p;
      const pt = path.getPointAtLength(at);
      const ahead = path.getPointAtLength(Math.min(len, at + 4));
      clip.setAttribute('height', pp.p >= 0.995 ? '1000' : (pt.y + 12).toFixed(1));
      const W = run.offsetWidth, H = run.offsetHeight;
      // Side-view rig: face the direction of travel and lean into the curve.
      const dx = (ahead.x - pt.x) * (W / 100), dy = (ahead.y - pt.y) * (H / 1000);
      const face = dx < 0 ? -1 : 1;
      const lean = Math.max(-18, Math.min(18, (Math.atan2(dy, Math.abs(dx) + 0.001) * 180) / Math.PI / 4));
      rider.style.transform = `translate(${(pt.x / 100 * W).toFixed(1)}px,${(pt.y / 1000 * H).toFixed(1)}px) translate(-50%,-50%) scaleX(${face}) rotate(${lean.toFixed(1)}deg)`;
      rider.style.opacity = pp.p < 0.004 || pp.p > 0.99 ? '0' : '1';
    };
    draw();
    gsap.to(pp, { p: 1, ease: 'none', onUpdate: draw, scrollTrigger: { trigger: run, start: 'top 70%', end: 'bottom 75%', scrub: 0.7, onRefresh: draw } });
    gsap.utils.toArray<HTMLElement>('.story .plate').forEach((el, i) => {
      gsap.from(el, { x: i % 2 ? 80 : -80, rotate: i % 2 ? 4 : -4, opacity: 0, duration: 0.7, ease: 'back.out(1.6)', scrollTrigger: { trigger: el, start: 'top 82%' } });
    });
  }, { scope, dependencies: [still] });

  return (
    <section id="run" className="sec s-run" ref={scope} aria-labelledby="run-h">
      <div className="wrap">
        <header className="sec-head">
          <span className="kicker">{runStory.kicker}</span>
          <h2 id="run-h">{runStory.title}</h2>
          <p className="sec-sub">{runStory.sub}</p>
        </header>
        <div className="story">
          <svg className="track" viewBox="0 0 100 1000" preserveAspectRatio="none" aria-hidden="true">
            <defs><clipPath id="trackClip" className="track-clip"><rect x="-10" y="0" width="120" height="0" /></clipPath></defs>
            <g clipPath="url(#trackClip)">
              <path d={TRACK} className="track-bed" />
              <path d={TRACK} className="track-tread l" transform="translate(-2.2 0)" />
              <path d={TRACK} className="track-tread r" transform="translate(2.2 0)" />
            </g>
            <path d={TRACK} className="track-path" />
          </svg>
          <div className="rider" aria-hidden="true"><Rig /></div>
          <ol className="steps">
            {runStory.steps.map((s, i) => (
              <li key={s.tag} className={`step step-${i}`}>
                <Plate color={s.color} tag={s.tag} title={s.title}>
                  <p>{s.body}</p>
                  <p className="note">{s.note}</p>
                </Plate>
              </li>
            ))}
          </ol>
        </div>
      </div>
    </section>
  );
}
