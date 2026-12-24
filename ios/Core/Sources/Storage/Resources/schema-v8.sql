-- On-device SQLite schema, version 8: a file put back from a backup.
-- Runs after schema-v7.sql, as the eighth GRDB migration, unchanged.

-- The number the file system gave this file. A copy gets another one, so a file that finds
-- another number than its own was put back from a backup. No row: not opened since version 8.
CREATE TABLE file_home (
  singleton   INTEGER PRIMARY KEY CHECK (singleton = 1),
  file_number INTEGER NOT NULL
);

-- The time between a backup and its restore. Nobody knows what was done in it.
CREATE TABLE gaps (
  id         TEXT PRIMARY KEY NOT NULL,
  -- The first and the last day with breaks nobody knows of, local dates.
  start_date TEXT NOT NULL CHECK (start_date GLOB '????-??-??'),
  end_date   TEXT NOT NULL CHECK (end_date GLOB '????-??-??' AND end_date >= start_date),
  -- Breaks of the first day nobody knows of, when others of that day are known.
  unknown    INTEGER NOT NULL DEFAULT 0 CHECK (unknown >= 0),
  -- When the restored file was opened. All breaks before it are dealt with.
  ended_at   INTEGER NOT NULL
);
