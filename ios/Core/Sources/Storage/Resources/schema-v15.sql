-- On-device SQLite schema, version 15: a walk just taken can be the break.
-- Runs after schema-v14.sql, as the fifteenth GRDB migration, unchanged.

-- The switch in the settings.
ALTER TABLE schedule ADD COLUMN counts_walks INTEGER NOT NULL DEFAULT 0 CHECK (counts_walks IN (0, 1));

-- The break became a walk because the phone had counted enough steps in the last ten minutes. Whatever it asked for before is gone:
-- a break is a walk or a set, never both.
ALTER TABLE breaks ADD COLUMN walked_before INTEGER NOT NULL DEFAULT 0 CHECK (walked_before IN (0, 1));
