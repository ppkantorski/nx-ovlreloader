# ☆ nx-ovlreloader

Starts [nx-ovlloader](https://github.com/ppkantorski/nx-ovlloader) again without a reboot, on Switch 1 and Switch 2. It comes with nx-ovlloader and [Ultrahand Overlay](https://github.com/ppkantorski/Ultrahand-Overlay), so you don't need to install it yourself.

- **nx-ovlreloader** (Switch 1, `420000000007E51B`): a system module that nx-ovlloader starts when it has to restart, such as after a new Overlay Memory size or an overlay crash. It waits for nx-ovlloader to end, starts it again and exits, so nothing stays in memory. Switch 2 doesn't need it: kaiHEN restarts the loader.
- **Ultrahand Reload** (both consoles, `/switch/Ultrahand-Reload/Ultrahand-Reload.nro`): run it from the homebrew menu to restart nx-ovlloader, or to start it if it isn't running.

## Building

Requires [devkitPro](https://devkitpro.org) with `devkitA64` and `libnx`. For Switch 2, also libounce and the kaiHEN SDK, as set up by [ounce-devkit](https://github.com/ouncebrew/ounce-devkit).

```sh
make            # or make nx: Switch 1 (the system module and Ultrahand Reload)
make ounce      # Switch 2 (Ultrahand Reload)
```

- The result is in `out/`, laid out as on the SD card. Both consoles use that folder, so build one at a time.
- `make dist` (or `make ounce dist`) zips it as `ovlr.zip` (or `ovlr-ounce.zip`), and `make clean` cleans both consoles.
- `make ounce LOGGING=1` makes Ultrahand Reload write its result to `/kaihen/ovl-reload.log`.

## License

Licensed under [GPLv2](LICENSE).

Copyright © 2025–2027 ppkantorski
