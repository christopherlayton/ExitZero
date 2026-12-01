#!/usr/bin/env bash
# Start sleep 30 in the background, kill it, wait for it, print its exit status.
sleep 30 &
pid=$!
kill "$pid"
wait "$pid"
echo $?
