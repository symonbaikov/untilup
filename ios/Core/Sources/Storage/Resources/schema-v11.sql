-- On-device SQLite schema, version 11: the boar remembers what he has shown.
-- Runs after schema-v10.sql, as the eleventh GRDB migration, unchanged.

-- By the name in the app. One that is not there was never seen.
CREATE TABLE stories (
  name     TEXT PRIMARY KEY NOT NULL,
  shown_at INTEGER NOT NULL
);
