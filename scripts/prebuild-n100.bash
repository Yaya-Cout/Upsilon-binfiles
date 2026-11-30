#!/bin/bash

set -euo pipefail

# Script that compiles Upsilon for every theme and language.

themes=(
    "arc_dark"
    "omega_shrek"
    "miami_vice"
    "omega_trans"
    "cursed_light"
    "omega_blink"
    "omega_kawaii"
    "omega_dracula"
    "ahegao"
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
    "https://github.com/ArtichOwO/WeebThemeOmega"
    "https://github.com/PierreDiab/Omega-FreeNumworks"
    #"https://github.com/Laporte12974/Yellowmega_Theme"
    #"https://github.com/Laporte12974/Yellowmega_Theme"
    "https://github.com/yannis300307/Upsilon-Catppuccin"
    "https://github.com/lemoustachu/Upsilon-Themes"
)
languages=(
    "en"
    "fr"
    "nl"
    "pt"
    "it"
    "de"
    "es"
    "hu"
)

JOBS=${JOBS:-$(nproc)}
OUTPUT_ROOT=${OUTPUT_ROOT:-output}
BINPACK_ROOT=${BINPACK_ROOT:-binpacks}
ONLY_THEME=${ONLY_THEME:-}
ONLY_LANGUAGE=${ONLY_LANGUAGE:-}
BINPACK_DIR="$BINPACK_ROOT/n100"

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

for i in "${!themes[@]}"
do
    theme=${themes[i]}
    if [[ -n "$ONLY_THEME" && "$theme" != "$ONLY_THEME" ]]; then
        continue
    fi
    theme_repo=${repos[i]-}

    for lang in "${languages[@]}"
    do
        if [[ -n "$ONLY_LANGUAGE" && "$lang" != "$ONLY_LANGUAGE" ]]; then
            continue
        fi

        artifact="$BINPACK_DIR/epsilon.onboarding.${theme}.${lang}.internal.bin"
        if file_is_ready "$artifact"; then
            echo "Skipping n100 $theme $lang, already built"
            continue
        fi

        build_dir="$OUTPUT_ROOT/release/device/n0100/${theme}.${lang}"
        log="$BINPACK_DIR/${theme}.${lang}.log"
        args=(
            "-j$JOBS"
            "MODEL=n0100"
            "THEME_NAME=$theme"
            "EPSILON_I18N=$lang"
            "BUILD_DIR=$build_dir"
        )
        if [[ -n "$theme_repo" ]]; then
            args+=("THEME_REPO=$theme_repo")
        fi
        args+=("$build_dir/epsilon.onboarding.two_binaries")

        echo "Compiling n100 $theme $lang ($((i + 1))/${#themes[@]})"
        if ! make "${args[@]}" &> "$log"; then
            echo "Build failed for n100 $theme $lang, see $log" >&2
            exit 1
        fi

        cp "$build_dir/epsilon.onboarding.internal.bin" "$artifact"
        write_checksum "$artifact"
    done
done
