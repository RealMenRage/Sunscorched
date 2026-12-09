import { Link } from 'react-router-dom'

export function RedeemPage() {
  return (
    <main className="stub-page">
      <h1>Redeem a gift code</h1>
      <p>
        Enter a promotional code once Turnstile and the gift-code API are live. This page is a
        route stub for Phase 2.
      </p>
      <Link className="btn btn-ghost" to="/">
        Back to home
      </Link>
      <p className="stub-note">Backend: Pages Function + Nakama gift-code engine (planned).</p>
    </main>
  )
}
