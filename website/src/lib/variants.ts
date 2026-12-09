// Style variants for review. Same content and motion; the look comes from
// src/styles/variant-<id>.css (scoped by html[data-variant]) plus a few per-variant props here.

export type VariantId = 'a' | 'b' | 'c' | 'd';

export type Variant = {
  id: VariantId;
  name: string;
  blurb: string;
  // Colours handed to three.js (CSS variables are not readable by WebGL materials).
  cell: { core: string; glow: string; slab: string; edge: string; light: string };
  themeColor: string;
};

export const variants: Variant[] = [
  {
    id: 'a',
    name: 'Hazard Tape',
    blurb: 'Loud and playful: sun-bleached sand, ink borders, hard shadows, riveted plates.',
    cell: { core: '#ffb21f', glow: '#ff7a1a', slab: '#bfe6e0', edge: '#2a1608', light: '#fff2d6' },
    themeColor: '#ffb21f',
  },
  {
    id: 'b',
    name: 'Night Convoy',
    blurb: 'Dark desert night, glowing amber cells, teal patina, rig headlights.',
    cell: { core: '#ffb000', glow: '#ff6a00', slab: '#123a3a', edge: '#5ff2d8', light: '#9fd8ff' },
    themeColor: '#0e0b14',
  },
  {
    id: 'c',
    name: 'Field Manual',
    blurb: 'Survey-map paper, contour lines, stencil type and rubber stamps.',
    cell: { core: '#e8892b', glow: '#c2410c', slab: '#d9cfb4', edge: '#1f2a44', light: '#fffaf0' },
    themeColor: '#efe6cf',
  },
  {
    id: 'd',
    name: 'Heat Mirage',
    blurb: '70s sunset poster: stripe sun, warm gradients, soft chunky shapes.',
    cell: { core: '#ffcc33', glow: '#ff4f5e', slab: '#ffd9b0', edge: '#5b1f4a', light: '#ffe8f0' },
    themeColor: '#ff7849',
  },
];

export function readVariant(): VariantId {
  const v = new URLSearchParams(window.location.search).get('v');
  return v === 'b' || v === 'c' || v === 'd' ? v : 'a';
}
