# In the Cron Clock

**cron** reads a line of five fields, then a command:

```text
minute  hour  day-of-month  month  weekday   command
45      6     *             *      1-5       /usr/local/bin/backup.sh
```

`*` is "every", `1-5` a range, `1,15` a list, `*/15` "every 15th". Weekdays run 0 to 7,
and both 0 and 7 are Sunday.

On a Mac, Apple's own guide calls cron deprecated in favour of **launchd**, whose jobs are
property lists in `~/Library/LaunchAgents`. A launchd schedule (`StartCalendarInterval`)
has no ranges or steps: each combination is its own dictionary. And launchd runs a job it
missed while the Mac slept as soon as it wakes; cron just skips it.

## Then

Install a crontab that runs `/usr/local/bin/backup.sh` at 6:45 on weekdays (pipe the line
into `crontab -`), then list it with `crontab -l`. (`crontab` is a stand-in here.)
