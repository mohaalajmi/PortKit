# PortKit · 2.0 beta 1

أداة للآيفون تحوّل ملفات NES وGB وGBC المتوافقة إلى تطبيقات IPA مستقلة. اختر ملف اللعبة مباشرة أو ZIP يحتوي على لعبة NES واحدة، اكتب اسم اللعبة وصدّر التطبيق. تحتاج توقيع الأداة وكل لعبة قبل التثبيت. لا توجد ألعاب مرفقة.

## On iPhone

Sign and install PortKit on an arm64 iPhone with iOS 15 or newer. Select a local .gb, .gbc, .nes or a ZIP containing one .nes (4 MiB input limit). Review the board and size, name your game, export, then sign and install the resulting IPA separately. Use only cartridges you have permission to convert and distribute. Files are processed locally.

Play in landscape with translucent touch controls or an iOS extended gamepad. Use the D-pad or left stick to move, bottom and left face buttons for NES A and B, left shoulder for Select and Menu for Start.

## Game Boy and Game Boy Color

Experimental export accepts raw 32 KiB to 2 MiB cartridges with matching power-of-two size codes, a valid header checksum and board IDs 00–03, 0F–13 or 19–1B. No boot ROM is needed. Initialization approximates post-boot registers. Use the menu checkpoint to persist progress. Automatic battery saves are not implemented.

This is hybrid recompilation. Each ROM byte gets a direct ARM64 branch to a specialized SM83 opcode implementation when exported. The runtime resolves bank addresses, reads operands, and handles writable code and bus conflicts dynamically. It uses [SameBoy Core 1.0.2](https://github.com/LIJI32/SameBoy/tree/v1.0.2/Core) for instruction semantics, timing, graphics, sound and state handling. The Expat notice ships in the builder and handheld exports. These apps still emulate hardware. No third-party iOS frontend is included.

## NES compatibility

| Mapper | Board | PRG limit | CHR |
|---|---|---|---|
| 0 | NROM | 32 KiB | RAM or 8 KiB ROM |
| 2 | UxROM | 256 KiB | RAM |
| 3 | CNROM | 32 KiB | 8–32 KiB ROM |
| 7 | AxROM | 256 KiB | RAM |
| 66 | GxROM | 128 KiB | 8–32 KiB ROM |

Power-of-two bank counts only. Trainers, battery saves, four-screen mirroring and execution from RAM are unsupported. A recognized header does not guarantee working gameplay.

PortKit patches a prebuilt ARM64 template with an operand and a branch to a compiled instruction handler per PRG byte. It dispatches by mapped address at runtime. The cartridge data is embedded in each export. NES video, sound and hardware are simulated. This is a hybrid recompiler, not a source-level rewrite.

## Build

On macOS with Xcode and Python 3, run `bash build.sh` from a clean checkout. The script verifies the pinned dependency, builds three iPhone targets, packages `build/PortKit-2.0-beta1.ipa` and runs synthetic cartridge tests against the template and host runtime. Tests do not execute iOS UI or ARM64 template code. In GitHub Actions, download PortKit-unsigned after a successful run.

## Third-party code

Uses [NESRecomp v0.5.0](https://github.com/mstan/nesrecomp/tree/v0.5.0) under PolyForm Noncommercial. See upstream terms before use or redistribution. Packages include license notices for NESRecomp, TriCNES and emu2413. No Apple SDK, signing keys or game files are included.

## 2.0 beta 1

يدعم التصدير التجريبي لألعاب NES وGame Boy وGame Boy Color. يفحص التطبيق ترويسات GBA وSMS وGG فقط. لا توجد محركات تشغيل أو تصدير لهذه الأجهزة في هذا الفرع.

- Select a compatible game file, then optionally pick a JPEG or PNG from Files. Icons are cropped to a square. Selecting another game resets the image.
- Open ☰ inside a newly exported game to save or restore one local checkpoint. Saving replaces the old checkpoint. Keep the same build and app installation. This is separate from battery-backed cartridge support.
- Connecting an extended gamepad hides touch controls except ☰. Disconnecting restores them. The menu allows a manual override.
- Raw file inspection accepts up to 32 MiB. ZIP import remains NES-only (4 MiB archive limit). Header detection is heuristic. Some homebrew or headerless games may not be recognized.
- Host tests verify checkpoint round trips for all five NES boards and synthetic header recognition for the five additional systems. Device testing remains pending.
