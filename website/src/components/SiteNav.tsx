import { Link } from 'react-router-dom'

export function SiteNav() {
  return (
    <header className="site-nav">
      <Link className="nav-brand" to="/">
        Sunscorch
      </Link>
      <nav className="nav-links" aria-label="Primary">
        <Link to="/redeem">Redeem</Link>
        <Link to="/account/delete">Account</Link>
      </nav>
    </header>
  )
}
