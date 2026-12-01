expect_exit 0
expect_file hello.sh --regex '^#!' --label "hello.sh starts with a shebang"
expect_mode hello.sh 755 --label "hello.sh is executable"
expect_stdout "Hello from the van"
expect_used ./hello.sh --label "Runs it as ./hello.sh"
