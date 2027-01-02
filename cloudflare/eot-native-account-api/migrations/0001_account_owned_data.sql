-- Additive, account-scoped data for the native EOT clients.
-- Existing EOT event, artist, profile and points rows are not modified.

CREATE TABLE IF NOT EXISTS user_saved_events (
  account_id TEXT NOT NULL,
  event_id TEXT NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (account_id, event_id),
  FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_user_saved_events_account_created
  ON user_saved_events(account_id, created_at DESC);

CREATE TABLE IF NOT EXISTS user_artist_follows (
  account_id TEXT NOT NULL,
  artist_id TEXT NOT NULL,
  created_at TEXT NOT NULL,
  PRIMARY KEY (account_id, artist_id),
  FOREIGN KEY (artist_id) REFERENCES artists(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_user_artist_follows_account_created
  ON user_artist_follows(account_id, created_at DESC);

-- Links a verified EOT login to an existing EOT achievement participant.
-- The app never creates or guesses participant IDs.
CREATE TABLE IF NOT EXISTS achievement_account_links (
  account_id TEXT PRIMARY KEY,
  participant_id TEXT NOT NULL UNIQUE,
  linked_by TEXT NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (participant_id) REFERENCES achievement_participants(id) ON DELETE CASCADE
);
