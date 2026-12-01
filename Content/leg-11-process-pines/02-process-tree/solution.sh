#!/usr/bin/env bash
# Export TRIP=Utah, then have a child bash print it.
export TRIP=Utah
bash -c 'echo "$TRIP"'
