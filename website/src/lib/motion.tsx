import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';

// "still" = the visitor prefers reduced motion OR pressed "Pause motion" (WCAG 2.2.2).
// Components read it and either skip timelines or stop their loops.
type Motion = { still: boolean; paused: boolean; reduced: boolean; togglePause: () => void };

const MotionCtx = createContext<Motion>({ still: true, paused: false, reduced: true, togglePause: () => {} });
const KEY = 'sunscorch-motion';

function readPaused(): boolean {
  try { return localStorage.getItem(KEY) === 'paused'; } catch { return false; }
}

export function MotionProvider({ children }: { children: ReactNode }) {
  const mq = typeof window !== 'undefined' ? window.matchMedia('(prefers-reduced-motion: reduce)') : null;
  const [reduced, setReduced] = useState<boolean>(mq ? mq.matches : true);
  const [paused, setPaused] = useState<boolean>(readPaused);

  useEffect(() => {
    if (!mq) return;
    const on = () => setReduced(mq.matches);
    mq.addEventListener('change', on);
    return () => mq.removeEventListener('change', on);
  }, [mq]);

  useEffect(() => {
    document.documentElement.dataset.motion = paused || reduced ? 'still' : 'on';
    try { localStorage.setItem(KEY, paused ? 'paused' : 'on'); } catch { /* private mode */ }
  }, [paused, reduced]);

  const value: Motion = { still: reduced || paused, paused, reduced, togglePause: () => setPaused((p) => !p) };
  return <MotionCtx.Provider value={value}>{children}</MotionCtx.Provider>;
}

export const useMotion = () => useContext(MotionCtx);

export function hasWebGL(): boolean {
  try {
    const c = document.createElement('canvas');
    return !!(c.getContext('webgl2') || c.getContext('webgl'));
  } catch {
    return false;
  }
}
