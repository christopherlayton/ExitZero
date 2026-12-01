# Defaults

Apps keep their preferences as property lists in `~/Library/Preferences`, one per
**domain** (like `com.apple.finder`). `defaults` reads and writes them:

```bash
defaults read com.apple.dock autohide
defaults write com.apple.dock autohide -bool true
```

Writing another app's preferences while it runs can be undone by the app, so quit it
first. (Here `defaults` is a stand-in that keeps everything in your fake home.)

## Your turn

In the domain `app.exitzero.van`, set `name` to `Shebang`, then read it back.
