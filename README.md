# Watts

A tiny macOS menu bar app that shows how many watts your Mac is drawing.

<img src="screenshot.png" width="317" alt="Watts in the menu bar showing 44 W, with its menu open">

It reads the `PSTR` (total system power) sensor from the SMC every 2 seconds, without `sudo`, and shows the average of the last 3 readings. Click it for the average and peak since launch.

## Install

Needs macOS 13+ and the Xcode Command Line Tools.

```sh
./build.sh
open ~/Applications/Watts.app
```

## Notes

- The reading excludes power supply losses and separately powered monitors, so the draw at the wall is a bit higher.
- Only tested on a Mac Studio (M4 Max). If the sensor can't be read, it shows `– W`.
