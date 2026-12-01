expect_exit 0
expect_stdout "Trip: Moab, year: 2016 (2 arguments)"
run_script --args "Big Sur" 2014 extra
expect_stdout "Trip: Big Sur, year: 2014 (3 arguments)" --label "Works with other arguments"
