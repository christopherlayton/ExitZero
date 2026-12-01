# The Whole Shebang

The end of the road. Mags's note said everything you need is on the drive; one script
can now read all of it. Call it `shebang`:

```text
Usage: shebang [-n] [-v] [-o FILE]

$ shebang
2005 - Badlands: … nights, … miles
…
2024 - …: … nights, … miles
39 trips, … nights, … miles
Come back here: … (…)
```

Steps, checked in order:

1. **Usage.** `-h` prints `Usage: shebang [-n] [-v] [-o FILE]` and exits 0. An unknown
   option prints it on stderr and exits 2.
2. **The route.** One line per trip, in folder order: `YEAR - PLACE: N nights, M miles`,
   from each trip's `notes.txt`.
3. **Totals.** Then `T trips, N nights, M miles`, added up.
4. **Come back here.** Last, the place where her favourite shot
   (`favourites/come back here.tiff`) was taken: `Come back here: PLACE (YEAR)`.
5. **Write it down.** `-o FILE` writes the whole report to FILE and prints nothing. With
   `-n` too, print `Would write FILE` and write nothing.
6. **Logging and polish.** `-v` logs at least one `[info] …` line on stderr; without it
   stderr stays empty. ShellCheck finds nothing.

Everything from the whole trip is fair game: loops, parameter expansion, awk, functions,
getopts, sips. Take it a step at a time; the step bar shows where you are.
