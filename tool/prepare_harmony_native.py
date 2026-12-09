import gzip
import io
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGETS = (
    'embedding/engine/FlutterNapi.ets',
    'embedding/ohos/FlutterPage.ets',
    'embedding/engine/systemchannels/AccessibilityChannel.ets',
    'embedding/engine/systemchannels/PlatformChannel.ets',
    'util/StringUtils.ets',
)


def patch_source(data: bytes) -> bytes:
    return data.replace(
        b"import flutter from 'libflutter.so'",
        b"import * as flutter from 'libflutter.so'",
    )


def patch_archive(path: Path) -> int:
    compressed = path.read_bytes()
    if not compressed.startswith(b'\x1f\x8b'):
        return 0
    with tarfile.open(fileobj=io.BytesIO(gzip.decompress(compressed)), mode='r:') as source:
        output = io.BytesIO()
        changed = 0
        with tarfile.open(fileobj=output, mode='w', format=tarfile.PAX_FORMAT) as target:
            for member in source.getmembers():
                data = source.extractfile(member) if member.isreg() else None
                if member.name.startswith('package/src/main/ets/'):
                    relative = member.name.removeprefix('package/src/main/ets/')
                    if relative in TARGETS and data is not None:
                        original = data.read()
                        replacement = patch_source(original)
                        if replacement != original:
                            changed += 1
                        data = io.BytesIO(replacement)
                        member.size = len(replacement)
                target.addfile(member, data)
        if changed:
            temporary = path.with_suffix('.har.tmp')
            temporary.write_bytes(gzip.compress(output.getvalue(), mtime=0))
            temporary.replace(path)
        return changed


def main() -> None:
    archives = ROOT / '.toolchains/flutter-oh/bin/cache/artifacts/engine'
    archive_changes = sum(patch_archive(path) for path in archives.glob('ohos-*/flutter_embedding_*.har'))
    modules = ROOT / 'ohos/oh_modules/.ohpm'
    module_changes = 0
    for package in modules.glob('@ohos+flutter_ohos@*/oh_modules/@ohos/flutter_ohos'):
        for target in TARGETS:
            path = package / 'src/main/ets' / target
            if not path.is_file():
                continue
            original = path.read_bytes()
            replacement = patch_source(original)
            if replacement != original:
                path.write_bytes(replacement)
                module_changes += 1
    print(f'HarmonyOS native imports: {archive_changes} archive files, {module_changes} extracted files updated')


if __name__ == '__main__':
    main()
