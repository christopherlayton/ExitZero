# printf

`echo` is fine for quick messages, but it varies between shells (options like `-n` and
`-e`, and backslashes). **`printf`** behaves the same everywhere and lets you format:

```bash
printf 'Trip: %s, %d nights\n' "Moab" 6
```

The first argument is the format; each `%…` takes the next argument. Unlike `echo`, it adds
no newline unless you write `\n`.

Predict what each one prints in Bash.
