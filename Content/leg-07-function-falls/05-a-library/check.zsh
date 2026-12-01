expect_exit 0
t="$EXITZERO_WORK/2019/2019 - Black Hills/notes.txt"
expect_stdout "Black Hills: $(grep '^Miles:' "$t" | cut -d' ' -f2) miles in $(grep '^Nights:' "$t" | cut -d' ' -f2) nights"
expect_used source --message "Load the functions with source triplib.sh."
