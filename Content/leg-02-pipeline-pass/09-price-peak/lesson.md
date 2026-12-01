# Price Peak

Mags's receipts say what she paid. The **data bank** says what everyone paid:
`gasoline-weekly.csv` is the US Energy Information Administration's weekly average price of a
gallon of regular, from August 1990 to November 2026. It's real data, so it has a real quirk:
six weeks around New Year 1991 have no price at all.

```text
observation_date,GASREGW
1990-08-20,1.191
```

`sort` sorts whole lines as text unless you tell it otherwise:

| Option | Means |
|---|---|
| `-t,` | fields are separated by commas |
| `-k2` | sort by field 2 |
| `-n` | compare as numbers, so `10` comes after `9` |
| `-r` | reverse: biggest first |

Without `-n`, `sort` compares text, character by character, and `10.5` comes before `9.2`
because `1` comes before `9`.

## Your turn

Print the line for the week with the highest average price: its date and price, exactly as it
appears in the file.

> Empty prices count as smaller than any number for `sort -n`, so the six missing weeks sort
> to the top, out of the way.

*Data: U.S. Energy Information Administration, US Regular All Formulations Gas Price
[GASREGW], via FRED, Federal Reserve Bank of St. Louis. Public domain.*
