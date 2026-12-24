-- On-device SQLite schema, version 7: the boar.
-- Runs after schema-v6.sql, as the seventh GRDB migration, unchanged.

-- 1: a plain check mark at the end of a break, and nobody on Today.
ALTER TABLE schedule ADD COLUMN hides_boar INTEGER NOT NULL DEFAULT 0 CHECK (hides_boar IN (0, 1));
