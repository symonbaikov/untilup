-- On-device SQLite schema, version 13: the sound of the alarms.
-- Runs after schema-v12.sql, as the thirteenth GRDB migration, unchanged.

-- The name of a sound of the app. NULL: the system's own.
ALTER TABLE schedule ADD COLUMN alarm_sound TEXT;
