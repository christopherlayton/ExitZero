expect_exit 0
expect_stdout "5 Big Sur
5 White Sands
4 Glacier
3 Black Hills
3 Joshua Tree
3 Olympic Peninsula
2 Death Valley
2 Grand Canyon
2 Moab
2 Oregon Coast
2 Outer Banks
2 Utah" --label "Twelve places, most visits first"
expect_used declare -A --label "Uses an associative array (declare -A)"
