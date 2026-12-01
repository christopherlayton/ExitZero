#!/usr/bin/env bash
# Print the van's odometer, set owner to You, print the owner.
plutil -extract odometer raw van.plist
plutil -replace owner -string "You" van.plist
plutil -extract owner raw van.plist
