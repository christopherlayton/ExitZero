# A Loop at the Prompt

Loops aren't only for scripts. At the prompt, a whole loop fits on one line, with `;`
where the line breaks would be:

```bash
for f in *.txt; do wc -l "$f"; done
```

## Your turn

At the prompt, make `sorted/2019`, `sorted/2021` and `sorted/2022` with a single `for`
loop, then list `sorted`.
