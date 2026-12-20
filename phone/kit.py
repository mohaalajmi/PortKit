"""Package an existing arm64 iPhoneOS executable as an unsigned IPA."""
import hashlib, plistlib, shutil, struct, sys, zipfile, zlib
from pathlib import Path
root, framework = map(Path,sys.argv[1:])
app=root/'Payload/PortKit.app'
exe=app/'PortKit'
blob=exe.read_bytes()
magic,cpu,sub,kind,ncmd=struct.unpack_from('<5I',blob)
assert (magic,cpu,kind)==(0xfeedfacf,0x100000c,2)
pos=32
ios=False
for _ in range(ncmd):
    cmd,size=struct.unpack_from('<II',blob,pos)
    if cmd==0x32: ios=struct.unpack_from('<I',blob,pos+8)[0]==2
    pos+=size
assert ios
def chunk(tag,payload):
    return struct.pack('>I',len(payload))+tag+payload+struct.pack('>I',zlib.crc32(tag+payload))
for size in [120,180]:
    pixels=bytearray()
    for y in range(size):
        pixels.append(0)
        for x in range(size):
            i,j=12*x//size,12*y//size
            mark=(3<=i<5 and 2<=j<10) or (5<=i<9 and j in (2,3,6,7)) or (8<=i<10 and 3<=j<=6)
            pixels.extend((83,234,190) if mark else (255,125,103) if 7<=i<9 and j==9 else (13,19,33))
    name='Icon60@%dx.png'%(size//60)
    (app/name).write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',size,size,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(pixels))+chunk(b'IEND',b''))
meta=dict(CFBundleDisplayName='Port Kit',CFBundleName='PortKit',
 CFBundleIdentifier='com.mohaalajmi.portkit',CFBundleExecutable='PortKit',
 CFBundlePackageType='APPL',CFBundleInfoDictionaryVersion='6.0',
 CFBundleShortVersionString='2.0.0',CFBundleVersion='4',MinimumOSVersion='15.0',
 CFBundleSupportedPlatforms=['iPhoneOS'],LSRequiresIPhoneOS=True,
 UIDeviceFamily=[1],UIRequiredDeviceCapabilities=['arm64'],
 UILaunchScreen={},UIRequiresFullScreen=True,UIStatusBarHidden=True,
 UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait'],
 CFBundleIcons={'CFBundlePrimaryIcon':{'CFBundleIconFiles':['Icon60']}})
nes='com.mohaalajmi.portkit.nes'
meta['UTImportedTypeDeclarations']=[dict(UTTypeIdentifier=nes,UTTypeDescription='NES Cartridge',UTTypeConformsTo=['public.data','public.content'],UTTypeTagSpecification={'public.filename-extension':['nes']})]
meta['CFBundleDocumentTypes']=[dict(CFBundleTypeName='NES and ZIP',CFBundleTypeRole='Viewer',LSHandlerRank='Alternate',LSItemContentTypes=[nes,'public.zip-archive','com.pkware.zip-archive'])]
meta['LSSupportsOpeningDocumentsInPlace']=False
title=meta.copy()
for key in ['UTImportedTypeDeclarations','CFBundleDocumentTypes','LSSupportsOpeningDocumentsInPlace']:title.pop(key)
title.update(CFBundleDisplayName='Game',CFBundleName='Game',CFBundleExecutable='Game',CFBundleIdentifier='com.mohaalajmi.game',UISupportedInterfaceOrientations=['UIInterfaceOrientationLandscapeLeft','UIInterfaceOrientationLandscapeRight'])
(app/'title.plist').write_bytes(plistlib.dumps(title))
(app/'Info.plist').write_bytes(plistlib.dumps(meta))
for name,path in [('NESRecomp','LICENSE'),('TriCNES','runner/cyc/LICENSE.TriCNES'),('emu2413','runner/cyc/vendor/emu2413/LICENSE')]:
    shutil.copyfile(framework/path,app/(name+'-LICENSE.txt'))
ipa=root/'PortKit-2.0-preview.ipa'
with zipfile.ZipFile(ipa,'w',zipfile.ZIP_DEFLATED) as z:
    for f in sorted(app.iterdir()):
        if f.is_file(): z.write(f,str(f.relative_to(root)))
with zipfile.ZipFile(ipa) as z:
    assert not z.testzip()
    assert z.getinfo('Payload/PortKit.app/PortKit').external_attr>>16 & 0o111
print(ipa,hashlib.sha256(ipa.read_bytes()).hexdigest())
