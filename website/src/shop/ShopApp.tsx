// Web shop UI shell. DEMO ONLY: sign-in, characters, catalog and checkout are mocked.
// Real flow (docs/plans/store-iap.md): Apple/Google login -> Nakama session cookie,
// characters from Nakama, catalog from /api/shop/catalog, checkout via the payment provider,
// items granted server-side from the provider's signed webhook. The client never sends a price.
import { useEffect, useMemo, useRef, useState } from 'react';
import gsap from 'gsap';
import { useGSAP } from '@gsap/react';
import { MotionProvider, useMotion } from '../lib/motion';
import { Header, Footer } from '../components/Sections';
import { Plate } from '../components/Plate';
import { shopCopy as c, characters, products, payMethods, money, type Product } from '../content/shop';

type Tab = (typeof c.tabs)[number]['id'];
type Stage = 'review' | 'paying' | 'done';

function GemIcon() {
  return (
    <svg className="gem" viewBox="0 0 24 24" aria-hidden="true">
      <path d="M12 2 L19 8 L19 16 L12 22 L5 16 L5 8Z" /><path d="M5 8 L12 11 L19 8 M12 11 V22" />
    </svg>
  );
}

function ProductCard({ p, onBuy }: { p: Product; onBuy: (p: Product) => void }) {
  const bonus = p.webGems && p.appGems ? p.webGems - p.appGems : 0;
  return (
    <li className="prod">
      <Plate color={p.color} tag={p.tag ?? p.limit} title={p.name}>
        {p.webGems ? (
          <>
            <p className="gem-line"><GemIcon /><span className="gem-n num">{p.webGems.toLocaleString('en-US')}</span> gems</p>
            <p className="bonus">Includes <strong className="num">+{bonus.toLocaleString('en-US')}</strong> web bonus</p>
            <p className="vs-app">In-app: {p.appGems!.toLocaleString('en-US')} gems</p>
          </>
        ) : (
          <>
            <p className="contents">{p.contents}</p>
            {p.webExtra && <p className="bonus">Web bonus <strong className="num">{p.webExtra}</strong></p>}
            {p.webExtra && <p className="vs-app">In-app: no bonus</p>}
          </>
        )}
        <button type="button" className="btn buy" onClick={() => onBuy(p)}>
          Buy <span className="num">{money(p.price)}</span>
        </button>
      </Plate>
    </li>
  );
}

function Checkout({ p, charId, onClose }: { p: Product; charId: string; onClose: () => void }) {
  const [stage, setStage] = useState<Stage>('review');
  const [method, setMethod] = useState(payMethods[0]);
  const box = useRef<HTMLDivElement>(null);
  const ch = characters.find((x) => x.id === charId)!;
  const orderId = useMemo(() => `DEMO-${Math.random().toString(36).slice(2, 8).toUpperCase()}`, []);

  useEffect(() => {
    const prev = document.activeElement as HTMLElement | null;
    box.current?.querySelector<HTMLElement>('button')?.focus();
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); };
    document.addEventListener('keydown', key);
    document.body.classList.add('locked');
    return () => { document.removeEventListener('keydown', key); document.body.classList.remove('locked'); prev?.focus(); };
  }, [onClose]);

  const pay = () => {
    setStage('paying');
    // Demo only: the real page waits for the provider's checkout, then polls the order status.
    window.setTimeout(() => setStage('done'), 1200);
  };

  return (
    <div className="sheet-wrap" onClick={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <div className="sheet" role="dialog" aria-modal="true" aria-labelledby="co-h" ref={box}>
        <button type="button" className="sheet-x" onClick={onClose} aria-label="Close checkout">×</button>
        {stage !== 'done' ? (
          <>
            <span className="kicker">Checkout</span>
            <h2 id="co-h" className="sheet-h">{p.name}</h2>
            <dl className="summary">
              <div><dt>You get</dt><dd>{p.webGems ? `${p.webGems.toLocaleString('en-US')} gems` : `${p.name}${p.webExtra ? ` + ${p.webExtra}` : ''}`}</dd></div>
              <div><dt>Deliver to</dt><dd>{ch.name} · {ch.state}</dd></div>
              <div className="total"><dt>Total</dt><dd className="num">{money(p.price)}</dd></div>
            </dl>
            <fieldset className="methods">
              <legend>Pay with</legend>
              {payMethods.map((m) => (
                <label key={m} className={m === method ? 'on' : ''}>
                  <input type="radio" name="pm" value={m} checked={m === method} onChange={() => setMethod(m)} />
                  {m}
                </label>
              ))}
            </fieldset>
            <button type="button" className="btn pay" onClick={pay} disabled={stage === 'paying'}>
              {stage === 'paying' ? 'Processing…' : `Pay ${money(p.price)} (demo)`}
            </button>
            <p className="fine small">Tax is added at payment where it applies. Demo: no money moves.</p>
          </>
        ) : (
          <div className="done" role="status">
            <span className="kicker">Delivered</span>
            <h2 id="co-h" className="sheet-h">Check your mailbox, {ch.name}.</h2>
            <p>{p.name} is waiting in your in-game mail on {ch.state}.</p>
            <p className="small">Order {orderId} · receipt sent to your email.</p>
            <button type="button" className="btn" onClick={onClose}>Keep shopping</button>
          </div>
        )}
      </div>
    </div>
  );
}

function Shop() {
  const scope = useRef<HTMLElement>(null);
  const { still } = useMotion();
  const [signedIn, setSignedIn] = useState(false);
  const [charId, setCharId] = useState(characters[0].id);
  const [tab, setTab] = useState<Tab>('all');
  const [buying, setBuying] = useState<Product | null>(null);
  const [needSignIn, setNeedSignIn] = useState(false);
  const [claimed, setClaimed] = useState(false);

  const list = tab === 'all' ? products : products.filter((p) => p.category === tab);

  useGSAP(() => {
    if (still) return;
    gsap.from('.shop-hero .reveal', { y: 26, opacity: 0, duration: 0.5, ease: 'power2.out', stagger: 0.08 });
  }, { scope, dependencies: [still] });

  useGSAP(() => {
    if (still) return;
    gsap.from('.prod', { y: 34, opacity: 0, rotate: (i) => (i % 2 ? 1.5 : -1.5), duration: 0.45, ease: 'back.out(1.7)', stagger: 0.05 });
  }, { scope, dependencies: [tab, still] });

  const buy = (p: Product) => {
    if (!signedIn) { setNeedSignIn(true); document.getElementById('account')?.scrollIntoView({ behavior: still ? 'auto' : 'smooth', block: 'center' }); return; }
    setBuying(p);
  };

  return (
    <main id="main" ref={scope}>
      <p className="demo-tape" role="note">{c.demoBanner}</p>
      <section className="shop-hero" aria-labelledby="shop-h">
        <div className="wrap shop-hero-in">
          <span className="kicker reveal">{c.kicker}</span>
          <h1 id="shop-h" className="shop-title reveal">{c.title}</h1>
          <p className="sec-sub reveal">{c.sub}</p>
          <ul className="perks reveal">{c.perks.map((x) => <li key={x}>{x}</li>)}</ul>
        </div>
      </section>

      <section id="account" className={`account${needSignIn && !signedIn ? ' nudge' : ''}`} aria-label="Your account">
        <div className="wrap account-in">
          {!signedIn ? (
            <>
              <div>
                <p className="acc-h">{c.signInTitle}</p>
                <p className="small">{c.signInNote}</p>
              </div>
              <div className="acc-btns">
                <button type="button" className="btn alt" onClick={() => { setSignedIn(true); setNeedSignIn(false); }}>Sign in with Apple</button>
                <button type="button" className="btn alt" onClick={() => { setSignedIn(true); setNeedSignIn(false); }}>Sign in with Google</button>
              </div>
            </>
          ) : (
            <>
              <p className="acc-h">Deliver to</p>
              <div className="chars" role="radiogroup" aria-label="Character">
                {characters.map((ch) => (
                  <button key={ch.id} type="button" role="radio" aria-checked={ch.id === charId} className="char" onClick={() => setCharId(ch.id)}>
                    <strong>{ch.name}</strong><span>{ch.state} · {ch.level}</span>
                  </button>
                ))}
              </div>
              <button type="button" className="plink" onClick={() => setSignedIn(false)}>Sign out</button>
            </>
          )}
        </div>
      </section>

      <section className="sec catalog" aria-labelledby="cat-h">
        <div className="wrap">
          <div className="cat-head">
            <h2 id="cat-h">Pick your supplies.</h2>
            <div className="tabs" role="tablist" aria-label="Categories">
              {c.tabs.map((t) => (
                <button key={t.id} type="button" role="tab" aria-selected={tab === t.id} onClick={() => setTab(t.id)}>{t.label}</button>
              ))}
            </div>
          </div>

          <div className="daily">
            <div>
              <p className="daily-h">{c.daily.title}</p>
              <p>{c.daily.body}</p>
            </div>
            <button type="button" className="btn" disabled={!signedIn || claimed} onClick={() => setClaimed(true)}>
              {claimed ? c.daily.done : signedIn ? c.daily.cta : 'Sign in to claim'}
            </button>
          </div>

          <ul className="prods" key={tab}>
            {list.map((p) => <ProductCard key={p.sku} p={p} onBuy={buy} />)}
          </ul>
          <p className="fine small">{c.legal}</p>
        </div>
      </section>

      <section className="sec how-buy" aria-labelledby="how-h">
        <div className="wrap">
          <h2 id="how-h">Three taps. Done.</h2>
          <ol className="buy-steps">
            {c.steps.map((s, i) => (
              <li key={s.t}><span className="step-n">{i + 1}</span><h3>{s.t}</h3><p>{s.b}</p></li>
            ))}
          </ol>
        </div>
      </section>

      <section className="sec faq" aria-labelledby="faq-h">
        <div className="wrap narrow">
          <h2 id="faq-h">Questions</h2>
          {c.faq.map((f) => (
            <details key={f.q}><summary>{f.q}</summary><p>{f.a}</p></details>
          ))}
        </div>
      </section>

      {buying && <Checkout p={buying} charId={charId} onClose={() => setBuying(null)} />}
    </main>
  );
}

export default function ShopApp() {
  return (
    <MotionProvider>
      <a className="skip" href="#main">Skip to content</a>
      <Header current="/shop" cta={{ href: '/', label: 'Back to game' }} />
      <Shop />
      <Footer />
    </MotionProvider>
  );
}
