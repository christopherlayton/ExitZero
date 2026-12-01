expect_mode scripts/where.sh 755 --label "where.sh can be run (chmod +x)" \
  --message "Give scripts/where.sh the execute permission with chmod +x."
expect_history 'chmod*where.sh*' --label "You used chmod on where.sh"
expect_history 'ls -l*where.sh*' --label "You looked at its permissions with ls -l"
expect_pwd "2011/2011 - Death Valley" --label "You're in the Death Valley trip folder"
