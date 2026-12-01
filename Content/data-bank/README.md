# Data bank

Real public datasets for the text-processing legs. Levels read files only from their own
folder, so a level that uses one keeps an identical copy in its `files/`; the content validator
and a Swift test fail if a copy drifts from the file here.

## gasoline-weekly.csv

Weekly US average retail price of regular gasoline, all formulations, in US dollars per gallon,
from the week of 20 August 1990 to the week of 23 November 2026 (1,893 weeks).

- **Columns:** `observation_date` (the week, `YYYY-MM-DD`), `GASREGW` (price, dollars per gallon).
- **Missing values:** six weeks from 10 December 1990 to 14 January 1991 have no price (the
  field is empty). Kept as published.
- **Source:** U.S. Energy Information Administration, *US Regular All Formulations Gas Price*
  [GASREGW], retrieved from FRED, Federal Reserve Bank of St. Louis,
  https://fred.stlouisfed.org/series/GASREGW
- **Downloaded:** 2026-12-01 from https://fred.stlouisfed.org/graph/fredgraph.csv?id=GASREGW
  (32,176 bytes), unchanged.
- **Licence:** EIA data are in the US public domain; FRED asks for the citation above.
- **Used by:** `pipeline-pass.price-peak` (Leg 2).
