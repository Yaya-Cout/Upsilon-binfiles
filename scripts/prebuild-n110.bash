#!/bin/bash

set -e

# Script that compiles upsilon for all the given themes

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

echo Compiling for n110
echo ---

mkdir -p binpacks/n110

for i in "${!themes[@]}"
do
    theme_done=true
    for artifact in \
        "binpacks/n110/epsilon.onboarding.${themes[$i]}.A.bin" \
        "binpacks/n110/epsilon.onboarding.${themes[$i]}.B.bin" \
        "binpacks/n110/epsilon.onboarding.${themes[$i]}.external.bin" \
        "binpacks/n110/epsilon.onboarding.${themes[$i]}.internal.bin" \
        "binpacks/n110/${themes[$i]}.tgz"
    do
        if [ ! -f "$artifact" ]; then
            theme_done=false
            break
        fi
    done
    if [ "$theme_done" = true ]; then
        echo Skipping n110 "${themes[$i]}", already built
        continue
    fi

    echo Compiling for n110 "$i" out of ${#themes[@]}
    make cleanall &> /dev/null
    echo "Compilation start: $(date)" > binpacks/n110/"${themes[$i]}".legacy.log
    make -j8 THEME_NAME="${themes[i]}" "$([ "${repos[i]}" == "" ] && echo || echo "THEME_REPO=${repos[i]}")" binpack MODEL=n0110 &>> binpacks/n110/"${themes[i]}".legacy.log
    echo "Compilation end: $(date)" >> binpacks/n110/"${themes[$i]}".legacy.log

    echo "Compilation start: $(date)" > binpacks/n110/"${themes[$i]}".bl.log
    make -j8 THEME_NAME="${themes[i]}" "$([ "${repos[i]}" == "" ] && echo || echo "THEME_REPO=${repos[i]}")" &>> binpacks/n110/"${themes[i]}".bl.log
    echo "Compilation start: $(date)" >> binpacks/n110/"${themes[$i]}".bl.log

    mv output/release/device/n0110-bootloader/epsilon.onboarding.A.bin binpacks/n110/epsilon.onboarding."${themes[$i]}".A.bin
    mv output/release/device/n0110-bootloader/epsilon.onboarding.B.bin binpacks/n110/epsilon.onboarding."${themes[$i]}".B.bin

    mv "output/release/device/n0110/binpack-n0110-$(git rev-parse HEAD | head -c 7).tgz" binpacks/n110/"${themes[$i]}".tgz

    mv output/release/device/n0110/binpack/epsilon.onboarding.external.bin binpacks/n110/epsilon.onboarding."${themes[i]}".external.bin
    mv output/release/device/n0110/binpack/epsilon.onboarding.internal.bin binpacks/n110/epsilon.onboarding."${themes[i]}".internal.bin
done

if [ -f output/release/device/n0110/binpack/flasher.light.bin ]; then
    mv output/release/device/n0110/binpack/flasher.light.bin binpacks/n110/flasher.light.bin
fi
if [ ! -f binpacks/n110/flasher.light.bin ]; then
    make -j8 flasher.light.bin MODEL=n0110 &> binpacks/n110/flasher.light.log
    mv output/release/device/n0110/flasher.light.bin binpacks/n110/flasher.light.bin
fi

if [ ! -f binpacks/n110/bootloader.bin ]; then
    echo Building bootloader...
    make -j8 MODEL=n0110 bootloader &> binpacks/n110/bootloader.log
    mv output/release/device/n0110/bootloader.bin binpacks/n110/bootloader.bin
fi

echo Generating checksums...
for bin in binpacks/n110/*.bin
do
    shasum -a 256 -b "$bin" > "$bin".sha256
done

#Build simulators

#mkdir simulator
#for i in "${!themes[@]}"
#do
#    make cleanall
#    make -j THEME_NAME=${themes[i]} $([ "${repos[i]}" == "" ] && echo || echo "THEME_REPO=${repos[i]}") PLATFORM=simulator
#    mv output/release/simulator/linux/epsilon.bin simulator/epsilon.${themes[i]}.bin
#done

echo Done!
