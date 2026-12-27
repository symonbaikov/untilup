-- For one medal, "overcoming": how long the push-ups of a set took and whether they got hard. Only with 20 push-ups
-- every 20 minutes, for eight days, and not after the medal.
CREATE TABLE paces (
  break_id TEXT PRIMARY KEY NOT NULL REFERENCES breaks (id) ON DELETE CASCADE,
  seconds  REAL    NOT NULL CHECK (seconds > 0),
  was_hard INTEGER NOT NULL CHECK (was_hard IN (0, 1))
);
