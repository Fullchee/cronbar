<img src="assets/icon.png" width="128" alt="Cronbar icon: a clock inside a loop arrow">

# Cronbar

A macOS menu bar app for your launchd jobs. It lists the jobs in `~/Library/LaunchAgents` with their schedule, load state and last exit code.

## Install

Needs macOS 14 or later, on an Apple silicon or Intel Mac.

1. Download **Cronbar.zip** from the [latest release](https://github.com/Fullchee/cronbar/releases/latest).
2. Double-click the zip to unzip it.
3. Drag **Cronbar.app** into your **Applications** folder.
4. Open **Cronbar.app**. macOS blocks it the first time because it isn't notarized by Apple. Allow it once:
   - **macOS 15 or later**: click **Done** on the warning. Open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to "Cronbar was blocked". Enter your password, then click **Open Anyway** again.
   - **macOS 14**: right-click **Cronbar.app** in Applications, choose **Open**, then click **Open**.
5. Look for the clock icon in the menu bar. Cronbar has no window or Dock icon.
6. Cronbar turns on **Open at Login** the first time it runs, so it starts with your Mac. To stop that, click the clock and untick **Open at Login**.

**Prefer the terminal?** After step 3, run this instead of step 4:

```sh
xattr -dr com.apple.quarantine /Applications/Cronbar.app && open /Applications/Cronbar.app
```

### Update or uninstall

- **Update**: quit Cronbar from its menu, then repeat steps 1–4 and replace the old app.
- **Uninstall**: quit Cronbar from its menu and drag **Cronbar.app** to the Trash. Cronbar doesn't change your jobs or plists.

## Use

Click the clock to see one row per job: `label · on/off · schedule · last exit`. A number beside the clock shows how many loaded jobs last exited non-zero. Open a job's submenu to run it, turn it on or off, or open its logs.

## Describe a job

launchd has no description field, but it ignores keys it doesn't know. Cronbar reads `ServiceDescription`, a key Apple's own plists once used:

```xml
<key>ServiceDescription</key>
<string>Backs up my notes to iCloud</string>
```

Jobs without it still show their command. If a tool writes the plist for you, such as `brew services`, it may overwrite the key.

## More docs

- [The menu](docs/menu.md): what each dot, schedule word and action means, and which jobs are hidden.
- [Can't find the icon?](docs/troubleshooting.md): what to do when the clock doesn't show.
- [Develop](docs/development.md): build, test, lint and release Cronbar.
