import type { VariantId } from '../lib/variants';

// Hero background art, one per style variant. Pure SVG, decorative only.

function HazardSky() {
  return (
    <svg className="bd bd-a" viewBox="0 0 1440 520" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
      <g className="sun-rings">
        <circle cx="1120" cy="170" r="210" className="ring r3" />
        <circle cx="1120" cy="170" r="160" className="ring r2" />
      </g>
      <circle cx="1120" cy="170" r="112" className="sun" />
      <path className="ridge back" d="M0 360 C180 300 320 330 470 300 S760 250 900 300 1180 340 1440 280 V520 H0Z" />
      <path className="ridge mid" d="M0 410 C200 370 380 400 560 372 S880 340 1060 380 1300 400 1440 360 V520 H0Z" />
      <path className="glass" d="M0 452 H1440 V520 H0Z" />
      <g className="glints">
        <path d="M120 478 l14 -6 l14 6 l-14 6z" /><path d="M420 492 l10 -4 l10 4 l-10 4z" />
        <path d="M860 474 l14 -6 l14 6 l-14 6z" /><path d="M1260 488 l10 -4 l10 4 l-10 4z" />
      </g>
    </svg>
  );
}

function NightSky() {
  const stars = Array.from({ length: 46 }, (_, i) => {
    const x = (i * 233) % 1440;
    const y = (i * 97) % 300;
    return <circle key={i} cx={x} cy={y + 10} r={i % 5 === 0 ? 2.2 : 1.2} className={i % 3 === 0 ? 'star tw' : 'star'} />;
  });
  return (
    <svg className="bd bd-b" viewBox="0 0 1440 520" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
      <defs>
        <radialGradient id="moonGlow"><stop offset="0" stopColor="#ffd27a" stopOpacity=".55" /><stop offset="1" stopColor="#ffd27a" stopOpacity="0" /></radialGradient>
      </defs>
      {stars}
      <circle cx="1150" cy="140" r="160" fill="url(#moonGlow)" />
      <circle cx="1150" cy="140" r="54" className="moon" />
      <path className="ridge back" d="M0 380 L140 330 L260 360 L420 300 L560 350 L700 320 L860 360 L1000 310 L1160 350 L1300 320 L1440 350 V520 H0Z" />
      <path className="ridge mid" d="M0 430 L200 400 L380 420 L600 390 L820 425 L1040 395 L1260 420 L1440 400 V520 H0Z" />
      <path className="glass" d="M0 462 H1440 V520 H0Z" />
      <g className="beams">
        <path d="M300 452 L40 400 L40 500Z" /><path d="M520 452 L260 404 L260 500Z" />
      </g>
    </svg>
  );
}

function SurveyMap() {
  const rings = [60, 100, 140, 180, 220, 260, 300, 340];
  return (
    <svg className="bd bd-c" viewBox="0 0 1440 520" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
      <defs>
        <pattern id="grid" width="48" height="48" patternUnits="userSpaceOnUse"><path d="M48 0H0V48" className="gridline" /></pattern>
      </defs>
      <rect width="1440" height="520" fill="url(#grid)" />
      <g className="contours">
        {rings.map((r, i) => (
          <ellipse key={r} cx={1080 + i * 6} cy={250 - i * 4} rx={r * 1.35} ry={r * 0.8} transform={`rotate(${-12 + i * 2} 1080 250)`} />
        ))}
        {rings.slice(0, 5).map((r, i) => (
          <ellipse key={`s${r}`} cx={220 - i * 4} cy={420 + i * 3} rx={r * 1.2} ry={r * 0.55} transform="rotate(8 220 420)" />
        ))}
      </g>
      <path className="route" d="M80 470 C260 380 420 440 560 340 S860 260 1000 280 1220 200 1360 120" />
      <g className="xmark"><path d="M1340 104 l40 40 M1380 104 l-40 40" /></g>
      <g className="compass" transform="translate(110 110)">
        <circle r="54" /><path d="M0 -70 L12 0 L0 70 L-12 0Z" /><text y="-78" textAnchor="middle">N</text>
      </g>
    </svg>
  );
}

function StripeSun() {
  return (
    <svg className="bd bd-d" viewBox="0 0 1440 520" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
      <defs>
        <linearGradient id="sunGrad" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#ffe14d" /><stop offset=".55" stopColor="#ff9a3c" /><stop offset="1" stopColor="#ff4f5e" />
        </linearGradient>
        <clipPath id="sunCut">
          <rect x="0" y="0" width="1440" height="250" />
          <rect x="0" y="262" width="1440" height="22" /><rect x="0" y="298" width="1440" height="18" />
          <rect x="0" y="330" width="1440" height="14" /><rect x="0" y="358" width="1440" height="10" />
          <rect x="0" y="382" width="1440" height="6" />
        </clipPath>
      </defs>
      <circle cx="1060" cy="330" r="250" fill="url(#sunGrad)" clipPath="url(#sunCut)" className="ssun" />
      <path className="band b1" d="M0 400 C300 360 600 430 900 392 S1260 360 1440 390 V520 H0Z" />
      <path className="band b2" d="M0 438 C260 410 560 462 880 432 S1240 410 1440 430 V520 H0Z" />
      <path className="band b3" d="M0 474 C320 456 640 492 960 470 S1280 456 1440 468 V520 H0Z" />
    </svg>
  );
}

export function Backdrop({ variant }: { variant: VariantId }) {
  if (variant === 'b') return <NightSky />;
  if (variant === 'c') return <SurveyMap />;
  if (variant === 'd') return <StripeSun />;
  return <HazardSky />;
}
