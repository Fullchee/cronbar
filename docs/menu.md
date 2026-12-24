# The menu

**Menu bar icon**: a clock with a loop arrow when all jobs are fine. A number shows how many loaded jobs last exited non-zero.

**One row per job**: `label · on/off · schedule · last exit`, for example `com.me.backup · on · daily 09:00 · exit 0`.

- **Dots**: green for on, red for off, orange with an exclamation mark when the last run failed.
- **Schedule words**: `daily 09:00`, `hourly at :05`, `weekly Mon 08:30`, `monthly day 1 06:00`, `every 30 min`, `at login`, `always running`, `on file change`, `on demand`. Several calendar entries collapse to `daily 09:15 … 17:15 (9×)`.
- **Last exit**: `exit 0`, `exit 78`, `not run yet`, `killed by signal`, or `not loaded`.

**Submenu per job**: the top shows the job's description, how often it runs in plain words, and the command it runs. Then come these actions:

| Item | What it does |
|---|---|
| Run Now | `launchctl kickstart gui/$UID/<label>` |
| Turn Off | `launchctl bootout gui/$UID <plist>` (shown when loaded) |
| Turn On | `launchctl bootstrap gui/$UID <plist>` (shown when not loaded) |
| Open Log | Opens `StandardOutPath` |
| Open Error Log | Opens `StandardErrorPath`, when it differs from the out log |
| Reveal Plist in Finder | Selects the plist in Finder |

Turning a job on or off only loads or unloads it for this login session. It doesn't edit the plist, so a job turned off loads again at next login.

The menu refreshes every minute. The bottom of the menu has **Open LaunchAgents Folder**, **Refresh**, **Open at Login** and **Quit**.

## Hidden jobs

Known agents are hidden: labels starting `com.apple.`, `com.google.`, `homebrew.`, `sh.brew.roborev` and others. Every other agent shows, so you notice one a script added without asking. See `hiddenPrefixes` in `Sources/CronbarCore/Job.swift`.
