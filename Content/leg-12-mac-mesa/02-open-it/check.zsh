expect_exit 0
expect_mock_called open -a TextEdit README.txt --label "Opens README.txt with TextEdit"
expect_mock_called open https://www.nps.gov/acad/ --label "Opens the Acadia page"
