import { Link } from 'react-router-dom'

export function AccountDeletePage() {
  return (
    <main className="stub-page">
      <h1>Delete account</h1>
      <p>
        Account deletion will confirm identity and queue removal across game saves and linked
        login providers. Stub only — no form and no requests yet.
      </p>
      <Link className="btn btn-ghost" to="/">
        Back to home
      </Link>
      <p className="stub-note">Required for store compliance; wired after auth Pages Functions.</p>
    </main>
  )
}
