# A Launch Agent

A launchd job is a property list. The three keys that matter most:

- `Label`: a unique name, like `app.exitzero.backup`.
- `ProgramArguments`: the command, as an array (one element per argument).
- `StartCalendarInterval`: when, as a dictionary like `{Hour: 6, Minute: 45}`.

Your own agents live in `~/Library/LaunchAgents`, and `launchctl bootstrap gui/$(id -u)
FILE` loads one (`bootout` unloads it). `plutil` can build the file from the shell:

```bash
plutil -create xml1 job.plist
plutil -insert Label -string app.exitzero.backup job.plist
plutil -insert ProgramArguments -json '["/usr/local/bin/backup.sh"]' job.plist
```

## Your turn

Make `~/Library/LaunchAgents/app.exitzero.backup.plist` that runs `/usr/local/bin/backup.sh`
at 6:45 every day, check it with `plutil -lint`, and load it with `launchctl bootstrap`.
(Your home is a fake one, and `launchctl` is a stand-in.)
