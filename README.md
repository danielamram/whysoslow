# WhySoSlow

[![CI](https://github.com/danielamram/whysoslow/actions/workflows/ci.yml/badge.svg)](https://github.com/danielamram/whysoslow/actions/workflows/ci.yml)

**Your Mac is slow. WhySoSlow tells you why, in one sentence, with one button to fix it.**

**[⬇ Download for Mac](https://github.com/danielamram/whysoslow/releases/latest/download/WhySoSlow.dmg)** · free and open source · macOS 14 or later

<p align="center"><img src="docs/images/popover-low-power.png" width="366" alt="WhySoSlow's menu: Low Power Mode is on, so your Mac is running slower on purpose. Button: Open Battery Settings."></p>

It sits in your menu bar. The icon stays plain when nothing is wrong and turns orange when something is slowing your Mac down (red when it's serious). Activity Monitor, Stats and iStat Menus show numbers and graphs; WhySoSlow names the cause.

## Install

**Download** (easiest)

1. [Download WhySoSlow.dmg](https://github.com/danielamram/whysoslow/releases/latest/download/WhySoSlow.dmg).
2. Open it and drag **WhySoSlow** onto the Applications folder next to it.
3. Open WhySoSlow from Applications. A short welcome shows where its icon is in the menu bar.

It's signed and notarized by Apple, so it opens without warnings.

**Homebrew**

Run these one at a time in Terminal:

```sh
brew trust danielamram/tap
brew install danielamram/tap/whysoslow
```

Newer Homebrew needs the first line once, before it installs from a personal tap. If it says `Unknown command: trust`, your Homebrew is older: skip it and run the second line.

Either way, WhySoSlow updates itself (via [Sparkle](https://sparkle-project.org)). "Check for Updates…" is in the gear menu. Needs macOS 14 or later, Apple silicon or Intel.

## What it notices

| When… | It says |
|---|---|
| Low Power Mode is on | Your Mac is slower on purpose, plus your battery level if it's low |
| Your Mac is hot | It's slowing itself down to cool off (on Intel Macs, to what share of full speed), and which app is heating it |
| Memory runs short | Which app is using the most, with a button to quit it |
| One app keeps the processor busy for 15+ seconds | Which app, with buttons to quit it or open Activity Monitor |
| Spotlight is indexing | It will pass on its own |
| Drawing the screen is heavy | Closing windows helps |
| Your disk is almost full | How much is left, with a button to Storage settings |

It also tells you whether the app in front is the problem: *"In front: WhatsApp, light use."*

Helper processes count toward their app (40 Chrome helpers are "Google Chrome"), and anything started from your terminal counts toward the terminal.

## What it doesn't do

- No graphs, no history, no logging.
- No analytics. The only network request is the update check to GitHub, which asks your permission first and can be switched off.
- No admin password and no background helper.
- Nothing happens without a click. "Quit" asks the app to quit normally, so it can still ask you to save.

## Build

```sh
make test    # run the tests
make probe   # print what WhySoSlow sees right now, as JSON
make app     # build App/build/Build/Products/Release/WhySoSlow.app (needs xcodegen and a Developer ID)
make release # signed, notarized zip + appcast + cask in dist/ (uploads nothing)
```

## License

MIT
