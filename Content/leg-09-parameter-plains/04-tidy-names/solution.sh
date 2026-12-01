#!/usr/bin/env bash
# Print each drafts/ file name in lower case with spaces turned into dashes.
for f in drafts/*; do
  name=${f##*/}
  name=${name,,}
  echo "${name// /-}"
done
