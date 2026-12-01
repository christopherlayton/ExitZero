# The Photo Renamer

A Long Haul: the plan's own example. Photos named `IMG_0297.JPG`, `img_1249.jpeg` and
`photo 304.jpg` sort nowhere useful. Each photo file has a line `Taken: YYYY-MM-DD`;
rename every photo in a folder to **`YYYY-MM-DD_NNN.jpg`**, where `NNN` counts the photos
of that day (001, 002, …) in the folder's glob order.

```text
Usage: rename [-n] FOLDER

$ rename -n "2011/2011 - Acadia/photos"
DSC00286.JPG -> 2011-10-21_001.jpg
…
Would rename 8 photos
```

The step bar shows the steps. The Check tries each one on a fresh copy of the drive, in
order; a step counts once it and every step before it pass:

1. **Arguments.** No folder (or more than one): `Usage: rename [-n] FOLDER` on stderr,
   exit 2. A folder that doesn't exist: an error on stderr, exit 1.
2. **Dry run.** With `-n`, print `OLD -> NEW` (names only) for every photo, in glob order,
   and rename nothing.
3. **Rename.** Without `-n`, rename them all (print the same lines as you go).
4. **Report.** Finish with `Would rename N photos` or `Renamed N photos`.
5. **Clean.** ShellCheck finds nothing, and a good run prints nothing on stderr.

Run uses `-n` on the Acadia trip, so trying it is always safe.
