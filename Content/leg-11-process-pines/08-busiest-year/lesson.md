# The Busiest Year, in Parallel

Nineteen years of photos; nineteen counts that don't depend on each other. Run them all
at once (background jobs, or `xargs -P`), then compare.

## Your turn

Count the photos in every year folder **in parallel**, then print the year with the most
photos and its count, as `YEAR COUNT`. If several years tie, print each of them, in year
order, one per line.
