if [[ ! -f gb.tgz ]]; then
 curl -fsSL https://codeload.github.com/LIJI32/SameBoy/tar.gz/refs/tags/v1.0.2 -o gb.tgz
fi
echo '2dadfcc71cb7a425bfde497087c85ec2999213e519e9ed5ee06f0d57fee38c51  gb.tgz' | shasum -a 256 -c -
mkdir -p gb
tar xzf gb.tgz --strip-components=1 -C gb SameBoy-1.0.2/Core SameBoy-1.0.2/LICENSE
python3 phone/gbgen.py
gbflags=(-Igb/Core -Igb -Iphone -DGB_INTERNAL -DGB_DISABLE_CHEATS -DGB_DISABLE_CHEAT_SEARCH -DGB_DISABLE_DEBUGGER -DGB_DISABLE_REWIND -DGB_DISABLE_TIMEKEEPING '-DGB_VERSION="1.0.2"' -D_GNU_SOURCE -DPK_GB)
gbfiles=(gb/Core/{apu,camera,display,gb,joypad,mbc,memory,printer,random,rumble,save_state,sgb,timing,workboy}.c build/cpu.c phone/gbport.c)
gbobjects=()
for f in "${gbfiles[@]}" build/gbslots.s phone/Game.m phone/load.m; do
 obj=build/gb-$(basename "$f").o
 extra=()
 if [[ $f == *.m ]]; then extra=(-fobjc-arc -fblocks); fi
 clang "${opts[@]}" "${gbflags[@]}" ${extra[@]+"${extra[@]}"} -c "$f" -o "$obj"
 gbobjects+=("$obj")
done
ioslink build/Handheld "${gbobjects[@]}"
gboff=$("${nm[@]}" build/Handheld | awk '$3=="_gbslots"{print substr($1,9)}')
test -n "$gboff"
echo "#define GB_OFFSET 0x$gboff" >>phone/offset.h
cp build/Handheld "$app/handheld.dat"
chmod 644 "$app/handheld.dat"
cp gb/LICENSE "$app/SameBoy-LICENSE.txt"
clang -O1 "${gbflags[@]}" -DHOST "${gbfiles[@]}" tests/gb.c -lm -lz -o build/gbtest
build/gbtest
build/gbtest color test
