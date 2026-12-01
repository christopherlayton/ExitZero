expect_exit 0
expect_stderr_empty --label "No errors from Bash 3.2"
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
2 Utah" --label "The same twelve places, in Bash 3.2"
