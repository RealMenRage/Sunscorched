import { useEffect, useState } from 'react';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { MotionProvider } from './lib/motion';
import { readVariant, variants, type VariantId } from './lib/variants';
import { Hero } from './components/Hero';
import { Ribbon } from './components/Ribbon';
import { RunStory } from './components/RunStory';
import { Header, FieldNotes, Guilds, Threats, Signup, Footer, StylePicker } from './components/Sections';

export default function App() {
  const [vid, setVid] = useState<VariantId>(readVariant);
  const variant = variants.find((v) => v.id === vid)!;

  useEffect(() => {
    document.documentElement.dataset.variant = vid;
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', variant.themeColor);
    const url = new URL(window.location.href);
    url.searchParams.set('v', vid);
    window.history.replaceState(null, '', url);
    // Fonts and sizes differ per variant; re-measure scroll positions once the new styles apply.
    const id = requestAnimationFrame(() => ScrollTrigger.refresh());
    return () => cancelAnimationFrame(id);
  }, [vid, variant.themeColor]);

  return (
    <MotionProvider>
      <a className="skip" href="#main">Skip to content</a>
      <Header />
      {/* key remounts the page so every intro and ScrollTrigger rebuilds cleanly for the new look */}
      <main id="main" key={vid}>
        <span id="top" />
        <Hero variant={variant} />
        <Ribbon />
        <RunStory />
        <FieldNotes />
        <Guilds />
        <Threats />
        <Signup />
      </main>
      <Footer />
      <StylePicker current={vid} onPick={setVid} />
    </MotionProvider>
  );
}
