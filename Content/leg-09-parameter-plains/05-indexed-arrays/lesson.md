# Indexed Arrays

A variable holds one string; an **array** holds a list of them, each kept whole:

```bash
trips=("Big Sur" Moab "White Sands")   # three elements
echo "${trips[0]}"                      # Big Sur (Bash counts from 0)
echo "${#trips[@]}"                     # 3
for t in "${trips[@]}"; do …; done      # each element, spaces and all
trips+=(Kanab)                          # append
```

The braces matter: `$trips[1]` in Bash is `${trips}` (the first element) followed by the
text `[1]`. Predict each in Bash.
