import type { ReactNode } from 'react';

// Card used across sections. Each variant styles it differently (riveted plate, glowing panel,
// stamped index card, rounded poster tile). Rivets are empty spans so CSS can show or hide them.
export function Plate({ color, tag, title, children, as: Tag = 'h3' }: {
  color: string; tag?: string; title: string; children: ReactNode; as?: 'h3' | 'h4';
}) {
  return (
    <article className={`plate c-${color}`}>
      <span className="rivet tl" aria-hidden="true" /><span className="rivet tr" aria-hidden="true" />
      <span className="rivet bl" aria-hidden="true" /><span className="rivet br" aria-hidden="true" />
      {tag && <span className="plate-tag">{tag}</span>}
      <Tag className="plate-title">{title}</Tag>
      <div className="plate-body">{children}</div>
    </article>
  );
}
