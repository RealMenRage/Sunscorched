import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'
import { SiteNav } from './components/SiteNav'
import { useSmoothScroll } from './hooks/useSmoothScroll'
import { AccountDeletePage } from './pages/AccountDeletePage'
import { HomePage } from './pages/HomePage'
import { RedeemPage } from './pages/RedeemPage'

function AppRoutes() {
  useSmoothScroll()

  return (
    <div className="site-shell">
      <SiteNav />
      <Routes>
        <Route path="/" element={<HomePage />} />
        <Route path="/redeem" element={<RedeemPage />} />
        <Route path="/account/delete" element={<AccountDeletePage />} />
        <Route path="/delete-account" element={<Navigate to="/account/delete" replace />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </div>
  )
}

export default function App() {
  return (
    <BrowserRouter>
      <AppRoutes />
    </BrowserRouter>
  )
}
