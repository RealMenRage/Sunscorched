// Hero background art. Pure SVG, decorative only.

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

export function Backdrop() {
  return <HazardSky />;
}
