#!/bin/zsh
# Rename photos/IMG_NNNN.JPG to photos/2019-NNNN.jpg with zmv.
autoload -Uz zmv
zmv 'photos/IMG_(*).JPG' 'photos/2019-$1.jpg'
