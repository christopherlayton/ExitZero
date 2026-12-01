# Dry Run First

Anything that deletes should be able to say what it *would* delete first.

## Your turn

This folder has `.tmp` files scattered among real ones. Write a clean-up script:

- With `-n`, print `would remove NAME` for every `.tmp` file here, and change nothing.
- Without it, remove them, printing `removed NAME` for each.

The Check does a dry run, makes sure nothing changed, then does it for real. Some names
have spaces.
