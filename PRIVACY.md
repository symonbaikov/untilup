# Privacy

Untilup keeps what it knows on your phone. It has no server, no account, no analytics and no advertisements, and no code that uses the network.

| what | what for | what is kept |
| --- | --- | --- |
| Camera | counts squats and push-ups during a set | the number. With 20 push-ups every 20 minutes also how long a set took and whether it got hard, for one medal, and never in a copy: after eight days, or with the medal, the app forgets it. Pictures and the places of your joints are used at once and dropped |
| Motion | counts your steps during a walk. If you switch it on, also looks at the last ten minutes after you answer an alarm, so that a walk you have just taken can be your break | the number of steps, up to a hundred for each walk |
| Calendar, only if you allow it | lets a break wait until a meeting is over | start and end of the times you are busy. No titles, places or people. Nothing in the calendar is changed |
| Alarms | rings when it is time | your work days, hours and interval |

Also kept: when each break was due and how it ended, your medals and your settings.

**Where it is.** In one file in the app's own storage. A second small one holds the breaks of the coming week, today's count and your day streak for the
widget. The backup of your iPhone, in iCloud or on a computer, includes both when backups are on. That is between you and Apple; we cannot see it.

**A copy in a file.** "Save a copy" in the settings writes the whole history into a file, with your settings and the times you were busy, but no titles or names. The app does this
only when you tap it, and you choose where the file goes. If you put it into iCloud Drive or send it to somebody, it is there, too. The file is not encrypted.

**The widget**, if you add it, shows your next break, today's count, your day streak and, in the large size, the reps of the last seven days on the Home Screen or the Lock Screen, where others may see them.

**How to delete it.** Delete the app. That deletes the history, too, except in backups and copies you have made.

**Check it yourself.** You do not have to believe this page.

- Use the app in airplane mode. Everything works.
- Let iOS watch it. In the iPhone's Settings, under Privacy & Security, turn on [App Privacy Report](https://support.apple.com/102188). It collects from then on. After a few days,
  look under App Network Activity: Untilup should not be there. The camera is listed, for your sets.
- Read the code, or build the app from it. [README.md](README.md#check-it-yourself) says how to compare your build with the one GitHub makes.

What cannot be checked from outside: that the copy in the App Store was made from exactly this code. Apple encrypts it.

**What Apple tells us.** Apple gives every developer figures about their app, such as downloads, and reports of crashes from people who agreed to share them with developers
in the iPhone's Settings. That comes from Apple, not from the app.

**Without permissions.** Each of them can be refused, or taken back later in the Settings of the iPhone, and all but the alarms can be done without: count by hand, or leave the calendar off.

**Links.** "Privacy policy", "Questions and mistakes" and "See the code" in the app open GitHub in your browser, only when you tap them. The app passes nothing on.

**For developers.** Debug builds also write a text file about alarms and steps on the phone, and can hand the history to a computer connected by cable
(`tools/history.sh`). Builds for release can do neither.

If this ever changes, for instance with a history kept in your iCloud, it will be written here first. Questions: open an issue.
