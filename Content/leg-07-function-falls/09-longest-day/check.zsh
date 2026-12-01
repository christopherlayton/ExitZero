expect_exit 0
best=$(cd "$EXITZERO_WORK" && for t in 20*/*/; do m=$(grep '^Miles:' "$t/notes.txt" | cut -d' ' -f2); n=$(grep '^Nights:' "$t/notes.txt" | cut -d' ' -f2); echo "$(( m / n )) $(basename "$t")"; done | sort -rn | head -n 1)
expect_stdout "${best%% *} miles a night: ${best#* }" --label "Finds the trip with the most miles a night"
expect_function per_night
