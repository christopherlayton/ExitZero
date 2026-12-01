# In the Expansion Engine

Before a command runs, Bash rewrites its line in a fixed order:

1. **Brace expansion**: `day{1..3}` becomes `day1 day2 day3`.
2. **Tilde, variables and arithmetic**: `~`, `$trip`, `$(( ))`.
3. **Word splitting**: unquoted results are cut at spaces.
4. **Pathname expansion**: `*`, `?` and `[…]` become matching file names.
5. **Quote removal**.

The **Expansion Engine** shows each stage. Change the line, the variables and the files,
and watch what each stage does. Reach the goals, then stage 2 asks you to use brace
expansion in a real script.

Order explains surprises: braces come before variables, so `{1..$n}` doesn't work in Bash
(the braces are expanded while `$n` is still just text).

## Then

Make five folders, `day1` to `day5`, with a single `mkdir` command.
