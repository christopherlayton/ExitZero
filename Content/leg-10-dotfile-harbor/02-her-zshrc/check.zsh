expect_exit 0
expect_stdout "home='cd \"\$DRIVE/2024/2024 - Big Sur\"'" --label "Shows the home alias from her .zshrc"
expect_not_used cat --label "Loads the file instead of printing it" --message "Load it with source, then ask zsh: alias home."
expect_not_used grep --label "Asks zsh, not grep" --message "Load it with source, then ask zsh: alias home."
