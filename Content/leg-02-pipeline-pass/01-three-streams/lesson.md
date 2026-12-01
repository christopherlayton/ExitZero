# Three Streams

The fuel receipts are a pile of CSV files. Sifting them is a job for **pipes**, and pipes
make sense once you know that every command has three *streams*:

| Stream | Number | Normally |
|---|---|---|
| standard input, **stdin** | 0 | the keyboard |
| standard output, **stdout** | 1 | the screen |
| standard error, **stderr** | 2 | the screen |

The numbers are *file descriptors*. Results go to stdout and complaints to stderr, so
errors don't end up mixed into your data.

A **pipe**, `|`, connects one command's stdout to the next command's stdin:

```bash
cat fuel-2019.csv | wc -l
```

Small tools that each do one thing, joined by pipes, are the heart of the shell. This leg is
about building those pipelines.

> zsh note: pipes and streams work the same in zsh and Bash.

Answer the questions to carry on.
