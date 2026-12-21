#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ ! -f core.tgz ]]; then
 curl -fsSL https://codeload.github.com/mstan/nesrecomp/tar.gz/refs/tags/v0.5.0 -o core.tgz
fi
echo "2007bd6d2450f296c60d1f58197100cd9857c0326a14a6cc40eaccb5f0837790  core.tgz" | shasum -a 256 -c -
app=build/Payload/PortKit.app
mkdir -p upstream "$app"
tar xzf core.tgz --strip-components=1 -C upstream
python3 phone/gen.py
d=upstream/runner/cyc
src=(upstream/runner/src/mod_savestate.c upstream/runner/src/mod_function_hooks.c phone/run.c phone/instructions.c)
for f in cpu6502 hw_machine hw_mapper hw_fds hw_fds_audio hw_fds_hle vendor/emu2413/emu2413 hw_ppu hw_apu hw_palette cyc_trace cyc_ring cyc_ramview cyc_hooks cyc_mod cyc_state; do
 src+=("$d/$f.c")
done
common=(-O2 -ffunction-sections -fdata-sections -I"$d" -Iupstream/runner/include -Iupstream/common -Iphone)
sdk=${SDKROOT:-$(xcrun --sdk iphoneos --show-sdk-path)}
opts=(-target arm64-apple-ios15.0 -isysroot "$sdk" "${common[@]}")
link=(ld64.lld -arch arm64 -platform_version ios 15.0 16.5 -syslibroot "$sdk" -dead_strip)
nm=(llvm-nm)
gc=-Wl,--gc-sections
if [[ $(uname) == Darwin ]]; then
 link=(xcrun --sdk iphoneos clang -target arm64-apple-ios15.0 -isysroot "$sdk" -Wl,-dead_strip -Wl,-no_adhoc_codesign)
 nm=(xcrun nm)
 gc=-Wl,-dead_strip
fi
ioslink(){
 "${link[@]}" -o "$@" -lSystem -lobjc -lz -framework UIKit -framework Foundation -framework AVFoundation -framework GameController -framework QuartzCore -framework UniformTypeIdentifiers -framework CoreFoundation -framework CoreGraphics
}
objects=()
for f in "${src[@]}" phone/backend.c phone/table.s phone/Game.m phone/load.m; do
 obj=build/$(basename "$f").o
 extra=()
 if [[ $f == *.m ]]; then extra=(-fobjc-arc -fblocks); fi
 clang "${opts[@]}" ${extra[@]+"${extra[@]}"} -c "$f" -o "$obj"
 objects+=("$obj")
done
ioslink build/Game "${objects[@]}"
offset=$("${nm[@]}" build/Game | awk '$3=="_slots"{print substr($1,9)}')
test -n "$offset"
echo "#define SLOT_OFFSET 0x$offset" >phone/offset.h
cp build/Game "$app/runtime.dat"
chmod 644 "$app/runtime.dat"
source gbbuild.sh
clang "${opts[@]}" -fobjc-arc -fblocks -c phone/Builder.m -o build/Builder.o
ioslink "$app/PortKit" build/Builder.o
python3 phone/kit.py build upstream
cc "${common[@]}" -DHOST "$gc" "${src[@]}" tests/check.c -lz -lm -o build/check
for m in 0 2 3 7 66; do build/check "$m"; done
cc -Iphone tests/platform.c -o build/platform && build/platform
cc -Iphone tests/export.c -lz -o build/export
build/export
python3 - <<'PY'
import zipfile,plistlib
with zipfile.ZipFile('build/check-export.ipa') as archive:
    assert archive.testzip() is None
    root='Payload/Game.app/'
    assert archive.getinfo(root+'Game').external_attr>>16 & 0o111
    assert plistlib.loads(archive.read(root+'Info.plist'))['CFBundleExecutable']=='Game'
    assert len(archive.read(root+'Game.bin'))==32768
    assert 'Lior Halphon' in archive.read(root+'SameBoy-LICENSE.txt').decode()
PY
