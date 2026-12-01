cat > triplib.sh <<'EOF'
# triplib.sh - small functions for trip folders. Load it with: source triplib.sh
miles() { grep '^Miles:' "$1/notes.txt" | cut -d' ' -f2; }
nights() { grep '^Nights:' "$1/notes.txt" | cut -d' ' -f2; }
EOF
