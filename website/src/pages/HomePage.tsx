import { BeatsSection } from '../components/BeatsSection'
import { Hero } from '../components/Hero'

export function HomePage() {
  return (
    <>
      <Hero />
      <BeatsSection />
      <div id="wishlist" className="stub-page" style={{ minHeight: 'auto', paddingTop: '2rem' }}>
        <p className="stub-note">
          Waitlist signup wires up later with Pages Functions. No data collected on this stub.
        </p>
      </div>
    </>
  )
}
