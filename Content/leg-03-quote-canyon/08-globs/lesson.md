# Globs

A **glob** is a pattern the shell matches against file names:

| Pattern | Matches |
|---|---|
| `*` | anything (but not a leading `.`) |
| `?` | any one character |
| `[jJ]` | one of these characters |

`ls *.txt` doesn't give `ls` a star: the shell replaces `*.txt` with the matching names,
sorted, before `ls` runs.

**Quotes switch globs off**, so with a path that has spaces, quote the path and leave the
wildcard outside:

```bash
ls "2019/2019 - Black Hills/photos/"*.JPG
```

**`printf '%s\n' …`** prints each of its arguments on its own line, which makes it a good way
to see exactly what a glob produced.

## Your turn

Print the path of every file in `2019/2019 - White Sands/photos`, one per line, using a
glob.

> In Bash a glob that matches nothing is left as typed (`*.nothing`). In zsh it's an error:
> `no matches found`.
