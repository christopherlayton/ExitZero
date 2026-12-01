#!/usr/bin/env bash
# Print the notes.txt of the trip folder given as the first argument.
trip=$1
cat "$trip/notes.txt"
