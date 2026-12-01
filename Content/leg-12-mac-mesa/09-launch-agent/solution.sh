#!/usr/bin/env bash
# Build ~/Library/LaunchAgents/app.exitzero.backup.plist (backup.sh at 6:45 daily), lint it, load it.
agent=~/Library/LaunchAgents/app.exitzero.backup.plist
mkdir -p ~/Library/LaunchAgents
plutil -create xml1 "$agent"
plutil -insert Label -string app.exitzero.backup "$agent"
plutil -insert ProgramArguments -json '["/usr/local/bin/backup.sh"]' "$agent"
plutil -insert StartCalendarInterval -json '{"Hour":6,"Minute":45}' "$agent"
plutil -lint "$agent"
launchctl bootstrap "gui/$(id -u)" "$agent"
