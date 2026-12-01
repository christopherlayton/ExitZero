#!/usr/bin/env bash
# For each file in drafts/, print its name without the folder and the last extension.
for f in drafts/*; do
  name=${f##*/}
  echo "${name%.*}"
done
