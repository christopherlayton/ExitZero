# In the PATH Finder

When you type a name, Bash looks for it in this order:

1. an **alias** (in interactive shells),
2. a **keyword** like `if` or `for`,
3. a **function**,
4. a **builtin**, part of Bash itself, like `cd` or `echo`,
5. a file in each folder of **`$PATH`**, from left to right. The first match wins.

`type -a NAME` lists everything a name could be, in that order. The first one is what
runs; the rest are hidden behind it. That's how Homebrew's `/opt/homebrew/bin/bash`
(Bash 5) wins over `/bin/bash` (3.2): its folder comes first in `PATH`.

> Bash also remembers where it found each command (`hash`), so after changing `PATH` in a
> running shell, `hash -r` makes it look again. zsh's `whence -a` is its `type -a`.

## Then

Write a script that prints what kind of thing `cd` is (`type -t cd`) and then the path of
the `bash` that would run (`command -v bash`).
