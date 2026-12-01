# In the Pipeline Garage

A long pipeline is easier to build one stage at a time, looking at the text between stages.
That's what the **Pipeline Garage** is for: each stage is one command, and under it you see
exactly what it printed, which is what the next stage reads.

Here's the counting pipeline you'll use again and again:

| Stage | Does |
|---|---|
| `tail -n +2 FILE` | the data without the header |
| `cut -d, -f2` | just the town |
| `sort` | the same towns next to each other |
| `uniq -c` | each town once, with a count |
| `sort -rn` | biggest count first |

Build it in the Garage for the 2019 receipts. When every goal is reached, stage 2 asks you to
write the same thing as a one-line script.

> The Garage runs each stage on the saved output of the one before, so you can see it. A real
> pipeline runs all the stages at the same time, passing text along as it's made. The result is
> the same.
