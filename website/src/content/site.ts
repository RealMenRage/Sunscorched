// All home-page copy lives here so components stay presentation-only.
// Names follow docs/gdd/01-world-and-ip.md; run scripts/check_banned_terms.py after edits.

export const nav = [
  { href: '#run', label: 'The game' },
  { href: '#flats', label: 'The Flats' },
  { href: '#guilds', label: 'Guilds' },
  { href: '#threats', label: 'Threats' },
];

export const hero = {
  eyebrow: 'Mobile · iOS + Android · One thumb',
  leadIn: 'Drive into the glare.',
  rows: ['Sun', 'scorch'],
  sub: 'A one-handed arcade shooter with a full strategy game riding on its back. Blast a path across the Glass Flats, haul the loot home, grow your oasis and fight for your State.',
  primary: { href: '#signup', label: 'Get launch news' },
  secondary: { href: '#run', label: 'How it plays' },
  proof: [
    { k: '90 s', v: 'arcade runs' },
    { k: '4', v: 'rival guilds' },
    { k: '1', v: 'thumb needed' },
  ],
  cellHint: 'Drag the amber cell',
};

export const tape = 'ONE THUMB · RUN THE FLATS · BUILD THE OASIS · RAISE RIGRUNNERS · TAKE THE ZENITH CITADEL · ';

export const runStory = {
  kicker: 'How it plays',
  title: 'Run. Build. Conquer.',
  sub: 'Every short run feeds the long game. Nothing you earn on the track goes to waste.',
  steps: [
    {
      tag: '01 · Expedition Run',
      title: 'Drag. Dodge. Blast.',
      body: 'Your dust-rig rolls up a canyon track while your squad of Rigrunners fires on its own. Steer with one thumb, shoot the boost gates to grow the squad, then bring down the brood-mother at the end.',
      note: '+6 Rigrunners? take it.',
      color: 'amber',
    },
    {
      tag: '02 · Oasis Outpost',
      title: 'Haul it home.',
      body: 'Alloy, blueprints and hero XP from every run go into your outpost. Raise condensers, research tech, train troops and level your heroes between runs.',
      note: 'condensers first!!',
      color: 'teal',
    },
    {
      tag: '03 · State vs State',
      title: 'Take the Citadel.',
      body: 'Join a clan, capture cities on the world map and rally with your State against rival States. Eight-week seasons, a fresh zone each one, and the Zenith Citadel at the centre of it all.',
      note: 'see you at the Citadel',
      color: 'copper',
    },
  ],
};

export const flats = {
  kicker: 'The world',
  title: 'Welcome to the Glass Flats.',
  body: 'A century ago a solar array failed and the Flash fused a whole basin into glittering glass, broken by red canyons. Water comes up from deep aquifers through oasis condensers. Power comes from amber cells: resin-like crystals that drink sunlight and glow when charged. The guilds that survive live in armored dust-rigs of copper and canvas.',
  notes: [
    { text: 'amber cell = glows when charged', tilt: -4 },
    { text: 'dust storms every few days. stay inside the rig', tilt: 3 },
    { text: 'the glass is HOT. wear boots', tilt: -2 },
  ],
};

export const guilds = {
  kicker: 'Pick a side',
  title: 'Four guilds. One wheel.',
  sub: 'Every guild beats one and falls to another. Light blinds the miners, iron breaks the seals, medics outlast the raiders, and raiders strike from storms nobody can see through.',
  list: [
    { name: 'Heliograph Union', short: 'Union', role: 'Signal-mirror engineers and scouts.', perk: 'Vision · speed · crit', beats: 'Canyon Ironworks', color: 'brass' },
    { name: 'Canyon Ironworks', short: 'Ironworks', role: 'Miners and smelters who armor everything.', perk: 'Defense · HP · siege', beats: 'Oasis Wardens', color: 'rust' },
    { name: 'Oasis Wardens', short: 'Wardens', role: 'Keepers of the condensers, medics of the Flats.', perk: 'Healing · shields · sustain', beats: 'Dust-Viper Nomads', color: 'teal' },
    { name: 'Dust-Viper Nomads', short: 'Vipers', role: 'Glider-sail raiders who strike from storms.', perk: 'Burst · lethality', beats: 'Heliograph Union', color: 'ochre' },
  ],
};

export const threats = {
  kicker: 'Out on the glass',
  title: 'What wants your rig.',
  list: [
    { name: 'Burrow-stalkers', body: 'Armored six-legged swarms that tunnel under the glass and surface in waves.', level: 'Common' },
    { name: 'Canyon crawlers', body: 'Slow, huge broods carrying egg-sacs. Crack one and it splits into stalkers.', level: 'Boss' },
    { name: 'Scrap-raiders', body: 'Rival salvage gangs in patchwork rigs, after your cargo.', level: 'Raid' },
    { name: 'Rogue automatons', body: 'Old array-maintenance robots still running corrupted orders.', level: 'Relic' },
  ],
};

export const signup = {
  kicker: 'Coming soon',
  title: 'Be on the first convoy.',
  body: 'Sunscorch is in development for iOS and Android. Store pages and pre-registration open closer to soft launch.',
  badges: ['App Store · soon', 'Google Play · soon'],
};

export const footer = {
  tagline: 'One thumb. One scorched world.',
  credit: 'Portions of the motion and 3D code adapted from the Huggo Tape Template by Kedhareswer Naidu (MIT License).',
  creditHref: 'https://kedhar.pages.dev',
};
