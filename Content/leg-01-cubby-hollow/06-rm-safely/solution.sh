#!/usr/bin/env bash
# Delete the .tmp files in junk and the empty folder junk/empty.
# Keep junk/keep-me.txt and everything else.
rm junk/old-1.tmp junk/old-2.tmp junk/old-3.tmp
rmdir junk/empty
