-- On-device SQLite schema, version 12: after a late break the next one comes a full interval later.
-- Runs after schema-v11.sql, as the twelfth GRDB migration, unchanged.

-- From after_at to ends_at, the end of that work day, the slots of the schedule are none. In their place there is a
-- break at next_at and every interval from there on, each with a row in breaks and an alarm of its own ('due').
-- The latest one of a day is the one that holds.
CREATE TABLE shifts (
  after_at INTEGER PRIMARY KEY NOT NULL,
  next_at  INTEGER NOT NULL CHECK (next_at > after_at),
  ends_at  INTEGER NOT NULL CHECK (ends_at > after_at)
);
