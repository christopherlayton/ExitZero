# A Library

Functions you use in many scripts can live in one file, a **library**, loaded with
**`source FILE`** (or its short name, `.`). Sourcing runs the file *in the current shell*,
so the functions it defines stay defined.

`triplib.sh` has been put on the drive for you, with `miles TRIP` and `nights TRIP`.

## Your turn

Load the library and print `Black Hills: M miles in N nights` for `2019/2019 - Black Hills`,
using its functions.
