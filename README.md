# Notchify

A macOS menu bar app that drops a terminal down from the notch. Click the notch to open a shell, click it again or anywhere else to hide it. The shell keeps running while hidden.

## Requirements

- macOS 14 or later
- Xcode command line tools (`xcode-select --install`)

## Install

Download the latest `.dmg` from [GitHub Releases](https://github.com/idkgng676767/Notchify/releases), open it, and drag `Notchify.app` to Applications. This build is ad-hoc signed and not notarized, so macOS may require you to right-click the app, choose **Open**, and confirm the prompt on first launch.

## Build

```bash
bash scripts/build-app.sh
```

This produces `build/Notchify.app`.

## Run

```bash
open build/Notchify.app
```

Quit it with `killall Notchify`, or from its menu bar icon.

To start it at login, add `build/Notchify.app` in System Settings > General > Login Items.

## Notes

- The app is signed ad hoc, so macOS may ask you to confirm it the first time you open it. It is not notarized.
- On a Mac without a notch, the trigger is a pill in the middle of the menu bar.
- The shell is your login shell, so commands such as `claude` work if they are on your PATH.
