# Places, Twice or More

An **associative array** is keyed by text instead of numbers (Bash 4 and later):

```bash
declare -A visits
visits["Big Sur"]=1
echo "${visits["Big Sur"]}"     # 1
echo "${!visits[@]}"            # every key
```

## Your turn

Mags kept going back. Count how many times each place appears in the trip folders
(`2019/2019 - Utah` is one visit to `Utah`), and print every place she visited **more
than once**, as `COUNT PLACE`, most visits first, and places with the same count in
alphabetical order:

```text
5 Big Sur
…
```

The keys of an associative array come out in no particular order, so sort at the end.
