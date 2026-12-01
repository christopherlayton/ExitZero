for y in 2019 2021 2022; do expect_dir sorted/$y; done
expect_history 'for *' --label "You used a for loop"
expect_history 'ls*sorted*' --label "You listed sorted"
