// Wavy tape marquee on an SVG textPath; scrolls faster with scroll velocity and unrolls on scroll.
// Technique adapted from the Cobble site (portions from Huggo Tape Template by Kedhareswer Naidu, MIT License).
import { useEffect, useRef } from 'react';
import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { useGSAP } from '@gsap/react';
import { tape } from '../content/site';
import { useMotion } from '../lib/motion';

gsap.registerPlugin(ScrollTrigger);

export function Ribbon() {
  const box = useRef<HTMLDivElement>(null);
  const tp = useRef<SVGTextPathElement>(null);
  const { still } = useMotion();

  useEffect(() => {
    const el = tp.current, wrap = box.current;
    if (!el || !wrap || still) return;
    let cyc = 0, off = 0, boost = 0, lastY = window.scrollY, lt = 0, raf = 0, vis = false;
    const measure = () => { try { cyc = el.getComputedTextLength() / 3; } catch { cyc = 0; } };
    measure();
    document.fonts?.ready.then(measure);
    const tick = (t: number) => {
      raf = requestAnimationFrame(tick);
      const dt = Math.min(0.05, (t - lt) / 1000 || 0.016); lt = t;
      const sy = window.scrollY, v = Math.abs(sy - lastY) / Math.max(dt, 0.001); lastY = sy;
      boost = Math.max(boost * 0.94, Math.min(900, v * 0.4));
      if (cyc > 200) { off = (off + dt * (60 + boost)) % cyc; el.setAttribute('startOffset', (-off).toFixed(1)); }
    };
    const begin = () => { if (vis && !raf && !document.hidden) { lt = performance.now(); lastY = window.scrollY; raf = requestAnimationFrame(tick); } };
    const end = () => { if (raf) cancelAnimationFrame(raf); raf = 0; };
    const io = new IntersectionObserver((e) => { vis = e[0].isIntersecting; if (vis) begin(); else end(); });
    io.observe(wrap);
    const onVis = () => (document.hidden ? end() : begin());
    document.addEventListener('visibilitychange', onVis);
    return () => { end(); io.disconnect(); document.removeEventListener('visibilitychange', onVis); };
  }, [still]);

  useGSAP(() => {
    if (still) return;
    gsap.fromTo('.rb-svg', { clipPath: 'inset(0 100% 0 0)' }, {
      clipPath: 'inset(0 0% 0 0)', ease: 'none',
      scrollTrigger: { trigger: box.current, start: 'top 92%', end: 'top 45%', scrub: 0.6 },
    });
  }, { scope: box, dependencies: [still] });

  const text = tape.repeat(3);
  return (
    <div className="ribbon" ref={box} role="img" aria-label={tape.replace(/ · /g, ', ')}>
      <svg className="rb-svg" viewBox="0 0 1600 220" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
        <defs>
          <path id="wave" d="M-200 110 C0 30 200 30 400 110 S800 190 1000 110 S1400 30 1800 110 S2200 190 2400 110" />
        </defs>
        <use href="#wave" className="rb-under" transform="translate(0 14)" />
        <use href="#wave" className="rb-band" />
        <use href="#wave" className="rb-stripe" />
        <use href="#wave" className="rb-line" transform="translate(0 -46)" />
        <use href="#wave" className="rb-line" transform="translate(0 46)" />
        <text className="rb-text" dy="18">
          <textPath ref={tp} href="#wave" startOffset="0">{text}</textPath>
        </text>
      </svg>
    </div>
  );
}
