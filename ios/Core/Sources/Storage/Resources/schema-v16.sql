-- On-device SQLite schema, version 16: a break waits until it is answered, and can be put off.
-- Runs after schema-v15.sql, as the sixteenth GRDB migration, unchanged.

-- The user put off a break that was on: one is due at the end, whatever else was held.
ALTER TABLE holds ADD COLUMN postponed INTEGER NOT NULL DEFAULT 0 CHECK (postponed IN (0, 1));
-- The user was asked and wants the last break after work.
ALTER TABLE holds ADD COLUMN after_work INTEGER NOT NULL DEFAULT 0 CHECK (after_work IN (0, 1));
