# Tidy Names

For each file in `drafts/`, print a tidy version of its name (not the folder): **lower
case, with every space turned into a dash**. Keep everything else as it is:

```text
2019---utah-(final)-final.txt
```

Two expansions do it: `${name,,}` lowers the case and `${name// /-}` swaps every space.
Both need Bash 4 or later; on `/bin/bash` 3.2 you'd use `tr` instead.
