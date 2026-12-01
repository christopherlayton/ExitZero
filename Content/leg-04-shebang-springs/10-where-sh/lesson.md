# where.sh, Fixed

This is `scripts/where.sh` as Mags left it, with one line added at the top so it runs inside
the trip it was written for. It runs, but prints the trip in pieces.

## Your turn

Make it print `This trip is: ` and the trip folder's name on one line. While you're in
there, give it a shebang so it can run as `./where.sh`. Keep the `cd` line.

> A `$( )` starts fresh quoting: the quotes around the whole `echo` don't protect what's
> inside the brackets, so `"$PWD"` needs its own quotes there.
