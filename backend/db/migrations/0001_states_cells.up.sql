-- Realm cells and States (see docs/plans/backend-sharding.md).
CREATE TABLE realm_cells (
  cell_id TEXT PRIMARY KEY,
  ws_host TEXT NOT NULL,
  http_base TEXT NOT NULL,
  capacity_states INT NOT NULL DEFAULT 8,
  status TEXT NOT NULL CHECK (status IN ('active', 'draining', 'offline'))
);

CREATE TABLE states (
  state_id SERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  opened_at TIMESTAMPTZ NOT NULL,
  age_bracket TEXT NOT NULL,
  registration_count INT NOT NULL DEFAULT 0,
  status TEXT NOT NULL CHECK (status IN ('open', 'closed', 'merging', 'archived'))
);

CREATE TABLE state_cell_map (
  state_id INT PRIMARY KEY REFERENCES states (state_id),
  cell_id TEXT NOT NULL REFERENCES realm_cells (cell_id),
  pinned_until TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  version BIGINT NOT NULL DEFAULT 1
);

CREATE INDEX state_cell_map_cell_id_idx ON state_cell_map (cell_id);
