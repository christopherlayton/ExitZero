expect_exit 0
expect_stdout "160x120"$'\n'"2011-10-27 06:58:12"$'\n'"2011 - Acadia" --label "160x120, taken 2011-10-27 06:58:12, on the Acadia trip"
expect_used sips --label "Reads the image with sips"
