# Your Own Script

A script is just a text file, so a script can write another one:

```bash
printf '#!/usr/bin/env bash\necho Hi\n' > hi.sh
chmod +x hi.sh
./hi.sh
```

## Your turn

Write a script that creates `hello.sh`, which starts with a shebang and prints
`Hello from the van`; makes it executable; and runs it.
