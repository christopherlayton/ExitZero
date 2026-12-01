#!/usr/bin/env bash
# Set name to Shebang in the domain app.exitzero.van, then read it back.
defaults write app.exitzero.van name Shebang
defaults read app.exitzero.van name
