# Rules

How Untilup counts. The code that does it is in `ios/Core`, and the tests there hold it to this.

A break is due at a **slot**. The words in `code` are the ones in the database.

| rule | definition |
| --- | --- |
| slots | a grid from work start, every interval, strictly before work end. A late break moves the rest of the day. First slot = start: it rings at the time that was set |
| a break that waits | a break that has come is the only one until it is answered: done, skipped, passed or postponed. Nobody has to have opened the app for that: it is worked out from the clock and the history. While it waits there is no next one, so no countdown anywhere, and every way into the app leads to it. Any alarm that rings meanwhile reminds of the same break. At midnight it is missed, or an hour after its time when it rang shortly before. Only it is: the others planned for the time it waited were never due, so a day on which nobody came has one missed break. Not without permission for alarms: then nobody was called, and it is missed after 5 minutes |
| late break | answered more than two minutes after its time, in whatever way: the next one comes a full interval after that, on a whole minute, and the rest of the day follows from there. What was planned while it waited is no slot: not missed, and not in the day's total. So one late break can make a full day. Tomorrow is as the schedule says. What no longer fits before work ends is no slot either. An extra break moves nothing. Other hours or time off begin the day anew |
| after work | a break that still waits when work is over makes no sound any more, except to call back to a set that has begun. The page asks: do the last one, or end the day, which is a skip. Until midnight nothing changes by itself |
| "Start now" | takes the next slot of today early. With no slot left, creates a `manual` break (reps count, not part of the day's total). Leaving before the slot's time deletes the row and the slot rings as planned |
| grace window | 90 s without progress: starts when the alert is stopped or the mission opens, restarts on every counted rep. Five minutes after it has run out the break falls silent and the screen may lock, but the break stays. The next alarm, or the next look into the app, begins it anew. Not in a hold |
| a set and the next alarm | who answers an alarm or begins a set within 5 minutes of the next alarm is not called again by it: the rest of the day moves at once |
| empty day | a work day with zero slots is treated as a non-work day |
| day counts | on a work day: at least one completed, and either (completed + busy_skip) / slots >= 50% or every slot after the day's last restart completed or busy_skip |
| restart | the hours, days or interval changed, or time off ended, with breaks still left that day. Another exercise, another number of reps or a repair is none |
| another phone, from a backup | the history is as it was, no alarm is set and alarms may have to be allowed again: Today says so until they are. Breaks since the backup are neither done nor missed: those days end no streak, use no freeze and are empty in the calendar. The day of the backup can still count, by all its breaks, and the day of the restore by those that were left |
| what is a restored file | the number the file system gave `breaks.sqlite` is kept in it (`file_home`). A copy has another one. Not a marker outside the backup: Apple calls that flag guidance only. Whoever moves the file one day has to rename it, not copy it. A backup from before schema v8 has no number: its days are missed as before |
| a copy in a file | "Save a copy" writes the whole database into one file, without the paces for "overcoming". Putting it back replaces everything, in one step or not at all, and counts as a restored file also on the phone it was made on: the days since the copy are neither done nor missed. The alarms are not in it and are set anew. A file is refused when it is damaged, is not from the app, has no schedule, or is from a newer version; one from an older version is brought up to date |
| finished day | it counts and no slot is left. A changed schedule then starts the next day: today gets no new slots and no new alarms |
| time off | a switch. Nothing rings and no slot is missed. The day it begins cannot break the streak, also when an alarm was missed that morning |
| day streak | consecutive work days that count. Non-work days and time off neither add nor break. Today cannot break it until it ends. A missed work day uses a freeze if there is one, and leaves the streak as it was; without one it ends it. Before `schedule.freezes_from` an older rule holds: the first missed work day of a month passes |
| bolts and freezes | not stored, worked out with the streak. A day that counts gives 1 bolt, a full day 2; 10 bolts make a freeze by themselves, 2 at most, and a full stock gathers none. Everybody begins with 1 freeze. A frozen day is a missed one for the week and all medals |
| hidden streaks | a switch in Settings: no day or rep streak on Today, Progress and after a break. Both are still counted, and medals, the calendar and the bars stay |
| a day in the calendar | started: a break done, but it does not count. Counts: as above. Full: every slot completed or passed |
| more than last week or month | said only when there is more, compared up to the same day, and never when either period has time off or began before the app was used |
| last week and the year | sums of camera-counted reps, like lifetime reps. The year shows from 15 December to 31 January with at least 10 days that count |
| rep streak | reps from completed breaks since the last `skipped` or `missed` break; best = highest ever |
| lifetime reps | sum over completed breaks |
| counted by hand | offered when the camera fails, or runs 20 s without a rep. Finishes the break, so it counts for the day and its streak, and shows in today's reps. Left out of the rep streak, lifetime reps and rep medals, but does not end a rep streak. The two week medals are about breaks, so it counts for them. Nothing limits it: who stands still for 20 s can tap the alarm away |
| both exercises | in any order, also back and forth. Standing, the hips are far below the shoulders, in the push-up position about level: that tells which one it is. Reps beyond the chosen number do not count and do not put off the alarm |
| reps in a break | 5, 10, 15 or 20, chosen for squats and push-ups apart; ten at the start. A break under way keeps the number it began with |
| a different one each time | squats, push-ups and a walk take turns, at least two of them. Next is the one not had for the longest time, whatever became of it: done, skipped or missed. A break left before its time gives its turn back. A held break gets its turn when it comes. No chance is involved, so Today can say what is next |
| walk | another choice for a break: 100 steps, counted by the phone, no camera. A break is a walk or a set, never both |
| where steps count from | the first answer to the alarm (or "Start walking" when begun early), so who stops the alarm can walk off at once. Until the walk is done, skipped, passed or postponed. Postponed, they count from the next answer on |
| steps | are no reps. A walk counts for the day, the day streak and the week medals; it neither adds to nor ends the rep streak, and gives nothing towards lifetime reps and rep medals. Capped at the target, shown on their own |
| "I have walked" | offered a minute after the start, when no new step was counted for 20 s. Finishes the break like counting by hand. No steps are made up: the day keeps what the phone counted. Nothing limits it |
| a walk just taken | a switch in Settings, off at first. When an alarm was answered and the phone counted 100 steps in the last ten minutes, the user can take them as the break. The alarm rings all the same: the app cannot look before. The ten minutes go on while the alarm is on screen, so steps after it count as well. Steps up to the end of the last break done are left out, so none counts twice. Not for a break begun early, and not with a rep in the set. It becomes a walk that is done (`walked_before`), with 100 steps and no reps, so it counts for all that walks count for, distance too. When breaks take turns, what it replaced comes next |
| sound of the alarms | one for all, the system's unless another is chosen. An alarm keeps the sound it was set with, so a choice sets all of them again; while one rings, at the next look into the app. A sound this version does not have, and any on iOS 26.0, is the system's |
| widget | the app writes down what it needs (`Glance`) whenever something changes: the breaks of eight days, today's count, the streak, and the reps of today and the six days before. The widget never opens the history. A break nobody answers stays on it until work is over, and no time is shown meanwhile. It shows no time while an alarm is missing or not allowed. The streak goes when a day has passed that could have ended it, and after eight days without the app only the wish to open it is left |
| hold | a time in which nothing rings: 30, 60 or 90 minutes from Today or from the page of a break, or a busy calendar event. Not past midnight. Not offered during time off, without alarms, or when no break is left today. No second one while one runs |
| postponed | a hold from the page of a break: that break comes at the end, with the reps it has. As often as one likes, and no pass is used |
| a hold that goes past work | would take the last break with it, so the app asks first: do it at that time, or skip it and end the day. The same when a meeting in the calendar goes on from the end of the hold. The late one rings though work is over, and counts for the day |
| held slot | a slot in a hold is no slot: it is not missed, not in the day's total and not in the countdown. A slot done early stays done |
| due break | when a hold held at least one slot, one break is due at its end, unless the work day is over by then and the user has not asked for it: a meeting in the calendar that is longer than work takes the last break with it, and Today says so. It is a slot like any other: in the total, and it waits. The next one comes a full interval after it. It cannot be held by the hold it ends. The next slot is held too when it is less than 10 minutes later |
| ending a hold early | what was held so far is due now, also after work when it was wanted then; if nothing was, nothing is |
| overlapping holds | are one, and so one break. Events that touch as well |
| asked for the calendar | once, right after the first setup, and again on a phone that was never asked though a copy or a backup says that breaks wait. A no there turns the waiting off. During a meeting no trial break is offered |
| busy event | not all-day, not longer than 4 hours, not cancelled, not marked free, not declined by the user |
| Perfect week | every slot on every work day of a Monday-Sunday week is completed or busy_skip, with at least one completed each day. Judged for the current week only. Time off is left out, but at least half of the work days have to be left |
| 4-week streak | four weeks in a row in which every day with slots counts. Time off is left out; a week without slots is skipped |
| medals in general | worked out from the whole history each time, so a new kind counts what was done before it, with the date it was done. Given once, never taken back. Shown after a break only when that break earned it |
| rep medals | 100, 500, 1,000, 2,500, 5,000, 10,000 lifetime reps |
| break medals | 1, 10, 50, 100, 250, 500, 1,000, 2,500 breaks done: sets, walks and extra ones, also counted by hand or ended with "I have walked" |
| height | squats the camera counted, 40 cm each: Eiffel Tower 330 m, Burj Khalifa 828 m, Mont Blanc 4,806 m, Everest 8,849 m. No push-ups. |
| weight | push-ups the camera counted, 40 kg each (a guess: about two thirds of a body are on the arms): a car 2 t, an elephant 6 t, a dinosaur (brachiosaurus) 35 t, a blue whale 120 t |
| distance | steps in finished walks, 70 cm each: 10 km, half marathon |
| medal of the month | half of the month's work days count, in any order. Time off is not left out: half is little enough. Days before the first break and days to come are taken from today's schedule |
| best day, best week | more breaks in a day than on any day before, after at least 5 days with a break; more camera reps in a Monday-Sunday week than in any before, after at least 2 weeks with reps. One medal per record day or week, given at the moment it is beaten; its number grows if the day gets better |
| Back again | the first day that counts after 7 days or more without a break. Once. Not announced before |
| After the wait | a break that was held and done at or after its new time |
| First ring | ten breaks whose alarm was answered exactly once. Those started early do not count |
| Ahead | five breaks of the schedule finished before their time |
| Lightning | a set begun within ten seconds of its alarm, and finished. Not a walk, which begins with the answer, and nothing that did not ring |
| Pushed through | a set in which the last push-ups got hard, by the rule in [boar.md](boar.md#when-a-set-gets-hard), and the camera counted it to the end. With the boar hidden too. Only the medal is kept |
| All in one day | squats, push-ups and a walk on one day, whoever counted. Announced only to who does all three |
| By choice | an extra break on a day off: no slot that day and no work day, or time off |
| Overcoming | the rarest. Only with 20 push-ups every 20 minutes. Of the last seven days the first, today and at least five in all had three sets or more, counted by the camera to the end. The middle set of each day took no longer than that of the day before (2 % are the camera's), and today's a tenth less than the first day's. No day had more hard sets than the one before, and today none. Never announced: nobody should do 20 push-ups at every alarm for it |
| medals still to come | the next one of each kind, the nearest first. No reps or height for who only walks, no lightning either, no distance for who never does, no weight without push-ups |

Half of the breaks, the waiting until midnight and the grid of slots are choices. Ignoring an alarm and skipping it weigh the same for streaks.

## A break, step by step

The app does not run when an alarm fires: the system rings by itself, also while another break waits. So a break gets its row at the first contact, a button of the
alarm or the next look into the app, with the time it was due. Which comes first does not matter: both ask for the break that waits (`BreakStore.openWaiting`).

With the app on screen it looks every second. When an alarm begins to ring, the break comes up by itself behind the system's banner, and that is the first contact. The
alarm rings on until the user starts, skips, passes, postpones or stops it, and the 90 s begin anew when it is stopped. Untouched, it falls silent after 90 s and 5 min, and the page stays. The
page also comes up when the time has passed and no alarm was seen.

```
(no row)  --the slot time has come------> waits, known from the clock
(no row)  --first contact-------------> ringing   the earliest one that has come and has no answer
(no row)  --"Start now"---------------> ringing   the next one, before its time
ringing   --"Start the set"-----------> mission   grace_until = now + 90 s
mission   --targets reached------------> completed
mission   --counted rep---------------> mission   grace_until = now + 90 s again
mission   --grace_until passes---------> ringing   90 s with no rep; ring_count + 1, reps kept
ringing   --5 min unanswered-----------> ringing   grace_until = none: it waits without a sound
ringing | mission --postponed----------> scheduled at the end of the hold, reps kept
ringing | mission --busy skip (2/day)--> busy_skip
ringing | mission --skip, end the day--> skipped
ringing   --midnight-------------------> missed
```

Never more than one break is open, and never more than two are passed in a day.
