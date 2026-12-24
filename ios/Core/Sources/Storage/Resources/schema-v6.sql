-- On-device SQLite schema, version 6: bolts and streak freezes.
-- Runs after schema-v5.sql, as the sixth GRDB migration, unchanged.
--
-- Bolts and freezes are not stored: they follow from the days, like the streak.

-- The first day with freezes, a local date. NULL: from the beginning.
ALTER TABLE schedule ADD COLUMN freezes_from TEXT CHECK (freezes_from GLOB '????-??-??');
-- Who has a history keeps the streak it made under the old rule, one missed day a month.
UPDATE schedule SET freezes_from = date('now', 'localtime');

-- The last day whose freeze the user has seen, in days since 1970-01-01. The ice is shown once.
ALTER TABLE schedule ADD COLUMN freezes_shown INTEGER NOT NULL DEFAULT 0 CHECK (freezes_shown >= 0);
