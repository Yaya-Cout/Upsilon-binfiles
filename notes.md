# Updating prebuilt files

Ensure you aren't using freetype2 2.14.0 or later to prevent font bugs.
freetype2 version 2.13.3 is known to work.

## Making a new beta/official release

Build most files for N0100/N0110 using

```bash
bash ./prebuild-n100.bash
bash ./prebuild-n110.bash
```

This command have to be run at Upsilon repo root after copying the scripts from
the `scripts/` folder of this repo.

The release scripts keep a separate build directory for every variant. If a
build fails, run the same command again: completed variants are skipped and the
interrupted variant resumes from its existing objects. `JOBS`, `OUTPUT_ROOT`,
`BINPACK_ROOT` and `ONLY_THEME` can be set in the environment. `ONLY_LANGUAGE`
is N0100 only. The N0110 script builds the flasher only once.

## Local build measurements

Measured on 8 CPU cores with GCC ARM 16.2.0 and clean build directories:

| Test | Result |
| --- | --- |
| N0110 `epsilon_dark`, default LTO | 33.2 to 39.2 s |
| N0100 `upsilon_light` French, default LTO | 29.6 to 30.7 s |
| N0100 French with `ccache` | 29.8 s to 24.3 s |
| N0110 with `ccache` | 40.3 s to 39.8 s |
| Two N0100 builds, sequential `-j8` | 58.6 s |
| Two N0100 builds, concurrent `-j4` | 68.8 s |
| Resume N0100 from existing objects | 0.543 s |
| Skip a completed N0110 variant | 0.030 s |

Disabling LTO is not viable: the N0110 DFU image overflows its RAM buffer by
776 bytes. Forcing eight LTO jobs or disabling LTO compression did not improve
build time.

The duplicate N0100 `make` call costs 0.551 s, or 74.9 s across 136 variants.
A clean N0110 flasher build costs 3.018 s, so building it once instead of 16
times saves 45.3 s. The predictable saving is therefore about 120 s on this
machine. The larger, conditional gain is resuming after a failure without
redoing completed variants.

Then move the files from `binpack` to the appropriate folder in this repo.

Build files not built by the scripts:

- `n100/flasher.light.bin`
- `n100/flasher.light.bin.sha256`
- `n100/flasher.verbose.bin`
- `n100/flasher.verbose.bin.sha256`
- `n110/flasher.light.bin`
- `n110/flasher.light.bin.sha256`
- `n110/flasher.verbose.bin`
- `n110/flasher.verbose.bin.sha256`

```bash
make cleanall
make -j8 flasher.light.bin MODEL=n0100
make -j8 flasher.verbose.bin MODEL=n0100
make -j8 flasher.light.bin MODEL=n0110
make -j8 flasher.verbose.bin MODEL=n0110
mkdir binpacks
mkdir binpacks/n100
mkdir binpacks/n110
cp output/release/device/n0100/flasher.light.bin binpacks/n100/
cp output/release/device/n0100/flasher.verbose.bin binpacks/n100/
cp output/release/device/n0110/flasher.light.bin binpacks/n110/
cp output/release/device/n0110/flasher.verbose.bin binpacks/n110/
for bin in binpacks/*/*.bin
do
    shasum -a 256 -b $bin > $bin.sha256
done
```

The binary files along with their checksums should be found in the `binpacks`
folder and should be merged with the other built files.

<!-- TODO: Automate -->

TODO: Build simulators

## Building a new dev release

Run at Upsilon repo root:

```bash
bash ./prebuild-n100-dev.bash
bash ./prebuild-n110-dev.bash
```

TODO: Build simulators
