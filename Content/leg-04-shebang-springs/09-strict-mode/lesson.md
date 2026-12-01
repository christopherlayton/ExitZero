# Strict Mode

Many scripts start with:

```bash
set -euo pipefail
```

- **`-e`**: stop at the first command that fails.
- **`-u`**: treat an unset variable as an error.
- **`-o pipefail`**: a pipeline fails if any command in it fails.

It catches mistakes early, but `-e` has surprising exceptions, so it's no substitute for
checking what matters yourself. Predict what each snippet prints in Bash.
