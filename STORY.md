# Exit Zero — the story

## Premise

You've just bought a tired 1990s camper van called the *Shebang* from Mags Lund, a retired
surveyor who drove it for twenty years. Mags is heading overseas and left you three things: the
keys, the van's old dashboard laptop, and the **glovebox drive**, a folder tree of every trip she
took: photos named every which way, fuel-receipt spreadsheets in three date formats, campsite notes,
a route file, and a crate of half-finished shell scripts.

Her note, taped to the steering wheel:

> Everything you need to find my favourite places is on the drive. The laptop only speaks shell.
> Start in the driveway. — M.

Each leg of the trip teaches a skill, and with it you recover **one Postcard**: one of Mags's
favourite places, found by commands you can now write. By The Coast you'll have a script that
rebuilds her whole route from the archive, the same kind of tool you'd write to tame your own
folders of data files.

## Rules for the story

- **Every number is real for its source.** Numbers about Mags's trips come from the glovebox drive
  as `scripts/make_glovebox.swift` generates it; numbers about the wider world come from the
  data bank (`Content/data-bank/`). The command that produces each number is listed below, in the
  shell. If the data changes, rerun the commands and update the text.
- **The glovebox drive is fiction and says so.** Mags and her trips are made up; real places may be
  named (a national park, a highway), but nothing is claimed about real people.
- **Tell what the archive shows; don't solve the leg's puzzle.** A Postcard's text appears once the
  leg is complete; a leg's arrival text poses the question its skills answer.
- **Messy on purpose.** The drive's mess is the curriculum: spaces and parentheses in filenames,
  `IMG_0042.JPG` next to `img_42.jpeg`, a `.DS_Store` in every folder, Windows line endings in one
  CSV, dates as `2019-07-04`, `07/04/2019` and `4 Jul 2019`, a duplicate trip folder, a script
  that only works in Bash 3.2. Each problem is planted where a leg teaches the fix.

## Where the story appears

- **Leg arrival** (`briefing` in `leg.json`): shown in the leg panel on the Road Atlas.
- **Postcard** (`postcard` {title, place, text} in `leg.json`): shown once the leg is complete, on
  the completion card of the stop that completes it, and in the Postcard wall in the Logbook.
- **"From the glovebox" call-outs** in lessons, where a skill meets the archive.
- **Long Hauls** on The Coast use the whole drive; the finale, *The Whole Shebang*, is a single
  script (with usage, dry-run, logging and tests) that rebuilds Mags's route and prints her
  itinerary, then finds the place she marked "come back here".

## Legs, hooks and Postcards (plan; numbers filled in at the content steps)

| # | Leg | Arrival hook | Postcard (what the skill recovers) |
|---|---|---|---|
| 0 | The Driveway | The laptop boots to a blinking prompt. Learn to ask it where you are and what's here. | The drive's top-level folders: how many years of trips there are. |
| 1 | Cubby Hollow | The drive is a jumble. Make a home for things. | The oldest trip folder, found by sorting, and the first place it names. |
| 2 | Pipeline Pass | The fuel receipts hold the route, if you can sift them. | The town where Mags bought fuel most often (`cut \| sort \| uniq -c \| sort -rn`). |
| 3 | Quote Canyon | Half the filenames have spaces and some have `$` in them. | A photo folder that only opens when quoted properly, and the canyon it shows. |
| 4 | Shebang Springs | Mags's first script, `where.sh`, won't run. | `where.sh` running at last, printing the trip it was written for. |
| 5 | Fork Junction | Her notes rate campsites in three different ways. | The campsite she rated highest, by a script that understands all three. |
| 6 | Switchback Ridge | Four hundred photos, one at a time. | The busiest day of photos on any trip. |
| 7 | Function Falls | Her scripts repeat themselves; give them a toolbox. | The longest drive day, from a small library of trip functions. |
| 8 | Sed & Awk Badlands | Three date formats and Windows line endings in one file. | Total miles per year once the dates agree (and what a gallon cost each year). |
| 9 | Parameter Plains | Names like `2019 - Utah (final) FINAL.txt`. | Every place she visited more than once, counted in an associative array. |
| 10 | Dotfile Harbor | The laptop's shell still has Mags's prompt and aliases. | Her alias `home=` points at the place she calls home. |
| 11 | Process Pines | Her photo script takes an hour; run things side by side. | The year with the most photos, counted in parallel (three years tie, at 34 each). |
| 12 | Mac Mesa | The laptop is a Mac; use what's built in. | A photo's creation date and size (`sips -g`), placing her favourite shot. |
| 13 | The Coast | Put it all together. | *The Whole Shebang*: the full route, and "come back here". |
| 14 | *(optional)* Research Rig | Back from the road, with data of your own. | A one-command analysis pipeline: Rscript and Quarto, run from a script. |

## Commands that reproduce each number

Each command runs in the folder named, through the sandbox (`Shell/runner.zsh` with that folder
as the job's `files`), in Bash 5.

### Leg 0, Postcard 1: Nineteen Summers (checked 2026-11-30)
In `Content/glovebox` (seed 1990):

```bash
ls -d [0-9][0-9][0-9][0-9] | wc -l                                   # 19 year folders
ls -d [0-9][0-9][0-9][0-9] | head -1                                 # 2005
ls -d [0-9][0-9][0-9][0-9] | tail -1                                 # 2024
for y in $(seq 2005 2024); do [ -d "$y" ] || echo "missing $y"; done   # missing 2020
```

### Leg 1, Postcard 2: The First Summer (checked 2026-11-30)
In `Content/glovebox`:

```bash
ls | sort | head -1          # 2005
ls 2005 | sort | head -1     # 2005 - Badlands
```

### Leg 2, Postcard 3: The Home Pump (checked 2026-11-30)
In `Content/glovebox`:

```bash
tail -q -n +2 receipts/*.csv | wc -l                                         # 176 receipts
tail -q -n +2 receipts/*.csv | cut -d, -f2 | sort -u | wc -l                 # 44 towns
tail -q -n +2 receipts/*.csv | cut -d, -f2 | sort | uniq -c | sort -rn | head -1   # 39 Kanab
ls -d [0-9][0-9][0-9][0-9]/*/ | wc -l                                         # 39 trips
```

### Leg 3, Postcard 4: Spider Rock (checked 2026-12-01)
In `Content/glovebox`:

```bash
cat 'favourites/$ave for later/canyon.txt'   # Canyon de Chelly, Arizona. / Spider Rock at sunset, … / Go back in October.
```

### Leg 4, Postcard 5: This Trip Is (checked 2026-12-01)
In `Content/glovebox`, with the quoting fix from "where.sh, Fixed":

```bash
cd "2011/2011 - Death Valley" && echo "This trip is: $(basename "$PWD")"   # This trip is: 2011 - Death Valley
grep 'Written for' scripts/where.sh                                        # Written for the 2011 trip to Death Valley.
```

### Leg 5, Postcard 6: Five Stars (checked 2026-12-01)
In `Content/glovebox` (ratings drawn from the second generator, seed 2009):

```bash
grep -vc '^#' campsites.txt                        # 25 campsites
grep -v '^#' campsites.txt | grep -c '/5$'         # 8 rated out of 5
grep -v '^#' campsites.txt | grep -c '/10$'        # 8 rated out of 10
grep -v '^#' campsites.txt | grep -c '[*]$'        # 9 rated in stars
sed -n 2p .campsites.txt                           # - Muley Point, Utah
```
The best-campsite script (Fork Junction's last level) scores Muley Point 10, the only 10;
the next best are 9 (two 9/10s).

### Leg 6, Postcard 7: Twelve Frames (checked 2026-12-01)
In `Content/glovebox` (photo dates from the third generator, seed 2015):

```bash
ls 20*/*/photos/* | wc -l                                                   # 429 photos
cat 20*/*/photos/* | grep '^Taken:' | sort | uniq -c | sort -rn | head -2   # 12 on 2023-06-24, then 6
grep -l 'Taken: 2023-06-24' 20*/*/photos/* | cut -d/ -f2 | sort -u          # 2023 - White Sands
```

### Leg 7, Postcard 8: The Long Haul (checked 2026-12-01)
In `Content/glovebox` (miles and nights from each trip's notes.txt):

```bash
for t in 20*/*/; do m=$(grep '^Miles:' "$t/notes.txt" | cut -d' ' -f2); n=$(grep '^Nights:' "$t/notes.txt" | cut -d' ' -f2); echo "$(( m / n )) $m $n $(basename "$t")"; done | sort -rn | head -2
# 437 1750 4 2024 - Moab
# 250 1750 7 2023 - White Sands
```

### Leg 8, Postcard 9: What a Gallon Cost (checked 2026-12-01)
In `Content/glovebox`:

```bash
tail -q -n +2 receipts/*.csv | awk -F, 'match($1, /[0-9][0-9][0-9][0-9]/) { y = substr($1, RSTART, 4); s[y] += $5; c[y]++ } END { for (y in s) printf "%s %.2f\n", y, s[y] / c[y] }' | sort -k2 -n | sed -n '1p;$p'
# 2005 2.02
# 2024 3.59
```
(The receipts are fiction; the prices are made up to rise over the years.)


### Leg 9, Postcard 10: Back Again (checked 2026-12-01)
In `Content/glovebox`:

```bash
ls -d 20*/*/ | sed 's|^[0-9]*/[0-9]* - ||; s|/$||' | sort | uniq -c | awk '$1 > 1' | sort -k1,1nr -k2
# 5 Big Sur, 5 White Sands, 4 Glacier, 3 Black Hills, 3 Joshua Tree, 3 Olympic Peninsula,
# then 2 each: Death Valley, Grand Canyon, Moab, Oregon Coast, Outer Banks, Utah (12 places)
```

### Leg 10, Postcard 11: Home (checked 2026-12-01)
`laptop/` on the drive holds Mags's dotfiles (added by `scripts/make_glovebox.swift` in Step 13).

```zsh
source laptop/.zshrc; alias home
# home='cd "$DRIVE/2024/2024 - Big Sur"'
```
2024 - Big Sur is the latest of her five Big Sur trips (`ls -d 20*/*Big\ Sur*/`), and Big Sur ties
with White Sands for the most visits (Postcard 10). (Step 13 first called it the last trip on the
drive; it isn't: 2024 - Moab came after it, in August.)

### Leg 11, Postcard 12: Three Good Years (checked 2026-12-01)
In `Content/glovebox`:

```bash
for y in 20*/; do printf '%s %s\n' "$(find "$y" -path '*/photos/*' -type f | wc -l | tr -d ' ')" "${y%/}"; done | sort -rn | head -4
# 34 2023
# 34 2014
# 34 2010
# 31 2009
```
The tie wasn't planned: it is what the generator produced, and the postcard tells it as it is.

### Leg 12, Postcard 13: Come Back Here (checked 2026-12-01)
`favourites/come back here.tiff` is a real 160×120 TIFF written by `scripts/make_glovebox.swift`
(Step 14), with its date in the TIFF DateTime tag. In `Content/glovebox`:

```bash
sips -g pixelWidth -g pixelHeight -g creation "favourites/come back here.tiff"
#   pixelWidth: 160
#   pixelHeight: 120
#   creation: 2011:10:27 06:58:12
grep -rl "Taken: 2011-10-27" 20*/
# 2011/2011 - Acadia/photos/photo 1248.jpg
# 2011/2011 - Acadia/photos/photo 1257.jpg
```
Acadia is one of the four places she visited only once (Postcard 10's command lists the rest).

### Leg 13, Postcard 14: The Whole Shebang (checked 2026-12-01)
In `Content/glovebox`:

```bash
for f in 20*/*/notes.txt; do awk -F': ' '/^Nights/ {n=$2} /^Miles/ {m=$2} END {print n, m}' "$f"; done | awk '{n+=$1; m+=$2; c++} END {print c, n, m}'
# 39 511 42450
ls -d 20*/*/ | sed -n '1p;$p'
# 2005/2005 - Badlands/
# 2024/2024 - Moab/
```
