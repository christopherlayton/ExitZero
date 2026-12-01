# The Wrong Town

Mags tried to find her most visited fuel town for 2019. Her script runs without an error and
prints a town, but it's the wrong one.

That's the hardest kind of bug: nothing complains. The fix is to look at what each stage
prints. Take the pipeline apart in your head (or in the Pipeline Garage): what does `sort -n`
do with the counts, and is anything being counted that isn't a town?

## Your turn

Fix the script so it prints 2019's most visited town with its count, the way `uniq -c` prints
it. Keep it one pipeline.
