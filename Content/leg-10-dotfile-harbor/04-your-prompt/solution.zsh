#!/bin/zsh
# Set PROMPT in ~/.zshrc to: last folder name, space, %#, space.
print -r -- "PROMPT='%1~ %# '" >> ~/.zshrc
