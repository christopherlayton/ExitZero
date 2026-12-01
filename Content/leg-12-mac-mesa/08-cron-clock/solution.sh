#!/usr/bin/env bash
# Install a crontab line for /usr/local/bin/backup.sh at 6:45 on weekdays, then list it.
echo "45 6 * * 1-5 /usr/local/bin/backup.sh" | crontab -
crontab -l
