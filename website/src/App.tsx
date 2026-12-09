import { MotionProvider } from './lib/motion';
import { Hero } from './components/Hero';
import { Ribbon } from './components/Ribbon';
import { RunStory } from './components/RunStory';
import { Header, FieldNotes, Guilds, Threats, Signup, Footer } from './components/Sections';

export default function App() {
  return (
    <MotionProvider>
      <a className="skip" href="#main">Skip to content</a>
      <Header />
      <main id="main">
        <span id="top" />
        <Hero />
        <Ribbon />
        <RunStory />
        <FieldNotes />
        <Guilds />
        <Threats />
        <Signup />
      </main>
      <Footer />
    </MotionProvider>
  );
}
