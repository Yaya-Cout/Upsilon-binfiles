#!/bin/bash

set -euo pipefail

# Script that compiles Upsilon for every theme.

themes=(
    "arc_dark"
    "omega_shrek"
    "miami_vice"
    "omega_trans"
    "cursed_light"
    "omega_blink"
    "omega_kawaii"
    "omega_dracula"
    #"ahegao"
    "omega_freenumworks"
    #"yellowmega_light"
    #"yellowmega_dark"
    "catppuccin-mocha"
    "upsilon_dark"
    "epsilon_dark"
    "epsilon_light"
    "omega_dark"
    "omega_light"
    "upsilon_light"
)
repos=(
    "https://github.com/lolocomotive/Omega-Arc-Dark"
    "https://github.com/PierreDiab/Omega_Shrek.git"
    "https://github.com/akhilvanka/Miami-Vice"
    "https://github.com/coco33920/Omega-LGBT"
    "https://github.com/Syycorax/Omega-cursed"
    "https://github.com/virgilecheminot/Omega-Theme-Blink"
    "https://github.com/Omega-Numworks-Prod/Omega-Kawaii-Theme"
    "https://github.com/Ratakor/Omega-Dracula-Theme"
    #"https://github.com/ArtichOwO/WeebThemeOmega"
    "https://github.com/PierreDiab/Omega-FreeNumworks"
    #"https://github.com/Laporte12974/Yellowmega_Theme"
    #"https://github.com/Laporte12974/Yellowmega_Theme"
    "https://github.com/yannis300307/Upsilon-Catppuccin"
    "https://github.com/lemoustachu/Upsilon-Themes"
)

JOBS=${JOBS:-$(nproc)}
OUTPUT_ROOT=${OUTPUT_ROOT:-output}
BINPACK_ROOT=${BINPACK_ROOT:-binpacks}
ONLY_THEME=${ONLY_THEME:-}
BINPACK_DIR="$BINPACK_ROOT/n110"
FLASHER_ARTIFACT="$BINPACK_DIR/flasher.light.bin"
BOOTLOADER_ARTIFACT="$BINPACK_DIR/bootloader.bin"

mkdir -p "$BINPACK_DIR"

write_checksum() {
    local file="$1"
    (
        cd "$(dirname "$file")"
        shasum -a 256 -b "$(basename "$file")" > "$(basename "$file").sha256"
    )
}

file_is_ready() {
    local file="$1"
    [[ -s "$file" && -s "$file.sha256" ]] || return 1
    (
        cd "$(dirname "$file")"
        sha256sum -c "$(basename "$file").sha256" > /dev/null 2>&1
    )
}

theme_is_ready() {
    local theme="$1"
    local artifact
    for artifact in \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.A.bin" \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.B.bin" \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.external.bin" \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.internal.bin" \
        "$BINPACK_DIR/${theme}.tgz"
    do
        file_is_ready "$artifact" || return 1
    done
}

if ! file_is_ready "$FLASHER_ARTIFACT"; then
    flasher_dir="$OUTPUT_ROOT/release/device/n0110-flasher"
    echo "Building n110 flasher"
    make -j"$JOBS" MODEL=n0110 BUILD_DIR="$flasher_dir" "$flasher_dir/flasher.light.bin" \
        &> "$BINPACK_DIR/flasher.light.log"
    cp "$flasher_dir/flasher.light.bin" "$FLASHER_ARTIFACT"
    write_checksum "$FLASHER_ARTIFACT"
fi

for i in "${!themes[@]}"
do
    theme=${themes[i]}
    if [[ -n "$ONLY_THEME" && "$theme" != "$ONLY_THEME" ]]; then
        continue
    fi
    if theme_is_ready "$theme"; then
        echo "Skipping n110 $theme, already built"
        continue
    fi

    theme_repo=${repos[i]-}
    legacy_dir="$OUTPUT_ROOT/release/device/n0110/$theme"
    bootloader_dir="$OUTPUT_ROOT/release/device/n0110-bootloader/$theme"
    args=(
        "-j$JOBS"
        "THEME_NAME=$theme"
    )
    if [[ -n "$theme_repo" ]]; then
        args+=("THEME_REPO=$theme_repo")
    fi

    echo "Compiling n110 $theme ($((i + 1))/${#themes[@]})"
    if ! make "${args[@]}" MODEL=n0110 BUILD_DIR="$legacy_dir" \
        "$legacy_dir/epsilon.onboarding.two_binaries" \
        &> "$BINPACK_DIR/${theme}.legacy.log"; then
        echo "Build failed for n110 $theme, see $BINPACK_DIR/${theme}.legacy.log" >&2
        exit 1
    fi

    if ! make "${args[@]}" BUILD_DIR="$bootloader_dir" \
        "$bootloader_dir/epsilon.onboarding.bin" \
        &> "$BINPACK_DIR/${theme}.bl.log"; then
        echo "Build failed for n110 bootloader $theme, see $BINPACK_DIR/${theme}.bl.log" >&2
        exit 1
    fi

    cp "$bootloader_dir/epsilon.onboarding.A.bin" "$BINPACK_DIR/epsilon.onboarding.${theme}.A.bin"
    cp "$bootloader_dir/epsilon.onboarding.B.bin" "$BINPACK_DIR/epsilon.onboarding.${theme}.B.bin"
    cp "$legacy_dir/epsilon.onboarding.external.bin" "$BINPACK_DIR/epsilon.onboarding.${theme}.external.bin"
    cp "$legacy_dir/epsilon.onboarding.internal.bin" "$BINPACK_DIR/epsilon.onboarding.${theme}.internal.bin"

    staging="$legacy_dir/binpack"
    mkdir -p "$staging"
    cp "$FLASHER_ARTIFACT" "$staging/flasher.light.bin"
    cp "$legacy_dir/epsilon.onboarding.external.bin" "$staging/epsilon.onboarding.external.bin"
    cp "$legacy_dir/epsilon.onboarding.internal.bin" "$staging/epsilon.onboarding.internal.bin"
    for binary in "$staging"/*.bin
    do
        write_checksum "$binary"
    done
    tar -czf "$BINPACK_DIR/${theme}.tgz" -C "$legacy_dir" binpack

    for artifact in \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.A.bin" \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.B.bin" \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.external.bin" \
        "$BINPACK_DIR/epsilon.onboarding.${theme}.internal.bin" \
        "$BINPACK_DIR/${theme}.tgz"
    do
        write_checksum "$artifact"
    done
done

if ! file_is_ready "$BOOTLOADER_ARTIFACT"; then
    bootloader_dir="$OUTPUT_ROOT/release/device/n0110-bootloader-binary"
    echo "Building n110 bootloader"
    make -j"$JOBS" MODEL=n0110 BUILD_DIR="$bootloader_dir" bootloader \
        &> "$BINPACK_DIR/bootloader.log"
    cp "$bootloader_dir/bootloader.bin" "$BOOTLOADER_ARTIFACT"
    write_checksum "$BOOTLOADER_ARTIFACT"
fi

echo "Done!"
