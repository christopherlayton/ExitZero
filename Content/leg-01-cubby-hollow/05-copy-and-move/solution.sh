#!/usr/bin/env bash
# 1. Make folders backup and tools.
# 2. Copy README.txt into backup.
# 3. Move scripts/where.sh into tools.
mkdir backup tools
cp README.txt backup/
mv scripts/where.sh tools/
