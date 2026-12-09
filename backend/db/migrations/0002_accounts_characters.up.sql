-- Characters and Discord account links. Nakama owns auth users; we store game-side rows keyed by account_id (Nakama user UUID).
CREATE TABLE characters (
  character_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id UUID NOT NULL,
  state_id INT NOT NULL REFERENCES states (state_id),
  name TEXT NOT NULL,
  citadel_level SMALLINT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ,
  CONSTRAINT characters_account_state_uniq UNIQUE (account_id, state_id)
);

CREATE INDEX characters_account_id_idx ON characters (account_id);
CREATE INDEX characters_state_id_idx ON characters (state_id);

CREATE TABLE discord_links (
  account_id UUID PRIMARY KEY,
  discord_user_id TEXT NOT NULL UNIQUE,
  linked_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
