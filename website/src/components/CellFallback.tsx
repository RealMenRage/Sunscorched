// Static amber cell shown before the 3D chunk loads, or when WebGL is missing.
export function CellFallback() {
  return (
    <svg className="cell-fallback" viewBox="0 0 200 240" role="img" aria-label="An amber cell crystal on a glass slab">
      <ellipse cx="100" cy="214" rx="78" ry="14" className="cf-shadow" />
      <path d="M30 196 L100 176 L170 196 L100 216Z" className="cf-slab" />
      <path d="M100 20 L136 70 L136 150 L100 196 L64 150 L64 70Z" className="cf-core" />
      <path d="M100 20 L100 196 M64 70 L100 92 L136 70 M64 150 L100 128 L136 150" className="cf-facets" />
    </svg>
  );
}
