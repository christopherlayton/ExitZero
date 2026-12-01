# In the Process Tree

Each box in the tree is a process with its own copy of the variables. Copies go **down**
when a process starts: a subshell gets all of them, a new program only the exported ones.
Nothing ever comes back **up**.

- `( … )`: a subshell.
- `bash` (or `zsh`) started as a program: a child shell, which sees only exported variables.
- `… | { … }`: in Bash, every part of a pipe is a subshell. zsh runs the *last* part in
  the current shell, which is why `… | while read` keeps its variables in zsh.
- `{ … } &`: a background job, also a subshell.

## Then

Write a script that exports `TRIP=Utah` and then has a child Bash print it:
`bash -c 'echo "$TRIP"'`.
