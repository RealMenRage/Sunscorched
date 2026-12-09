// Web shop copy and a MOCK catalog for the UI shell.
// Real products, prices and bonuses will come from backend/config/balance/store.json through
// GET /api/shop/catalog (region-priced, server-authoritative). See docs/plans/store-iap.md.
// Nothing here is a real price or a promise.

export type Category = 'gems' | 'passes' | 'bundles';

export type Product = {
  sku: string;
  category: Category;
  name: string;
  contents: string;
  price: number; // USD, example only
  appGems?: number; // what the same price gives in-app
  webGems?: number; // what it gives on the web (base + web bonus)
  tag?: string;
  color: 'amber' | 'teal' | 'copper' | 'brass' | 'rust' | 'ochre';
  limit?: string;
  webExtra?: string; // web-only bonus on non-gem products (in-app gets none)
};

export const shopCopy = {
  demoBanner: 'Preview only · example prices · no real payments yet',
  kicker: 'Sunscorch Web Shop',
  title: 'Supply Depot',
  sub: 'Same account, same items, more gems. Buying here skips the app-store fee, so everything here carries a web bonus. Same price as in-app.',
  perks: ['Web bonus on everything', 'Apple Pay · Google Pay · card · PayPal', 'Lands in your in-game mail'],
  signInTitle: 'Sign in with the account you play with',
  signInNote: 'We never see your password. Purchases go to the character you pick.',
  tabs: [
    { id: 'all', label: 'Everything' },
    { id: 'gems', label: 'Gems' },
    { id: 'passes', label: 'Passes' },
    { id: 'bundles', label: 'Bundles' },
  ] as const,
  daily: { title: 'Daily web crate', body: '20 alloy and a 15-minute speed-up. Free once a day for signed-in players.', cta: 'Claim free', done: 'Claimed. See you tomorrow.' },
  steps: [
    { t: 'Sign in', b: 'Apple or Google, the same login as the game.' },
    { t: 'Pick your character', b: 'Choose the State and character to deliver to.' },
    { t: 'Buy in one tap', b: 'Pay with Apple Pay, Google Pay, card or PayPal. Items arrive in game mail within seconds.' },
  ],
  faq: [
    { q: 'Why is it better value than in-app?', a: 'App stores keep up to 30% of in-app purchases. On the web that fee does not apply, so we pass it back to you as a bonus on every item, at the same price.' },
    { q: 'Where do my items go?', a: 'To the in-game mail of the character you picked. Open the game and claim them from the mailbox.' },
    { q: 'Is it safe?', a: 'Payments are handled by a certified payment provider. We never see or store your card details.' },
    { q: 'Can I get a refund?', a: 'Contact support from the game or this site. Refunds follow our Terms of Service, which will be published before the shop opens.' },
    { q: 'Spending limits', a: 'You can set a monthly spending cap in game settings; it applies here too. Players under 18 have extra limits where the law requires.' },
  ],
  legal: 'Prices include tax where required. Sunscorch is in development; the shop opens closer to launch.',
};

export const characters = [
  { id: 'c1', name: 'Kestrel', state: 'State 12', level: 'Citadel lv 14' },
  { id: 'c2', name: 'Kestrel II', state: 'State 31', level: 'Citadel lv 6' },
];

export const products: Product[] = [
  { sku: 'gems_100', category: 'gems', name: 'Pouch of gems', contents: 'Gems', price: 0.99, appGems: 100, webGems: 120, color: 'amber' },
  { sku: 'gems_550', category: 'gems', name: 'Satchel of gems', contents: 'Gems', price: 4.99, appGems: 550, webGems: 660, color: 'amber' },
  { sku: 'gems_1200', category: 'gems', name: 'Crate of gems', contents: 'Gems', price: 9.99, appGems: 1200, webGems: 1440, color: 'amber', tag: 'Popular' },
  { sku: 'gems_2500', category: 'gems', name: 'Strongbox of gems', contents: 'Gems', price: 19.99, appGems: 2500, webGems: 3000, color: 'ochre' },
  { sku: 'gems_6500', category: 'gems', name: 'Rig hold of gems', contents: 'Gems', price: 49.99, appGems: 6500, webGems: 7800, color: 'ochre' },
  { sku: 'gems_14000', category: 'gems', name: 'Vault of gems', contents: 'Gems', price: 99.99, appGems: 14000, webGems: 16800, color: 'copper' },
  { sku: 'supply_card', category: 'passes', name: 'Monthly Supply Card', contents: 'Daily gems for 30 days, 2nd builder queue, +4 h Convoy Patrol cap', price: 4.99, color: 'teal', limit: '30 days', webExtra: '+120 gems' },
  { sku: 'season_pass', category: 'passes', name: 'Season Pass', contents: 'Premium reward track and an exclusive rig skin for this season', price: 9.99, color: 'teal', limit: 'This season', webExtra: '+240 gems' },
  { sku: 'growth_fund', category: 'bundles', name: 'Growth Fund', contents: 'Gems paid back at Citadel milestones', price: 9.99, color: 'brass', limit: 'Once per account', webExtra: '+240 gems' },
  { sku: 'skin_copper_sail', category: 'bundles', name: 'Copper Sail rig skin', contents: 'Cosmetic rig skin (+1% march speed, capped)', price: 4.99, color: 'rust', webExtra: '+120 gems' },
];

export const payMethods = ['Apple Pay', 'Google Pay', 'Card', 'PayPal'];

export const money = (n: number) => `$${n.toFixed(2)}`;
