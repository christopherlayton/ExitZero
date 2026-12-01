expect_exit 0
expect_stdout "184302"$'\n'"You" --label "Prints the odometer, then the new owner"
expect_file van.plist --contains "<string>You</string>" --label "van.plist now says the owner is You"
expect_used plutil --label "Uses plutil"
