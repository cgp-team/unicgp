from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = ROOT / '.toolchains/flutter/packages/flutter_tools/lib/src/build_system/targets/darwin.dart'
SNAPSHOT = ROOT / '.toolchains/flutter/bin/cache/flutter_tools.snapshot'
OLD = """    final ProcessResult verifyResult = await environment.processManager.run(<String>[
      'lipo',
      frameworkBinaryPath,
      '-verify_arch',
      ...archList,
    ]);

    if (verifyResult.exitCode != 0) {
      throw Exception(
        'Binary $frameworkBinaryPath does not contain architectures "$archs".\\n'
        '\\n'
        'lipo -info:\\n'
        '$lipoInfo',
      );
    }
"""
NEW = """    for (final String arch in archList) {
      final ProcessResult verifyResult = await environment.processManager.run(<String>[
        'lipo',
        frameworkBinaryPath,
        '-verify_arch',
        arch,
      ]);

      if (verifyResult.exitCode != 0) {
        throw Exception(
          'Binary $frameworkBinaryPath does not contain architectures "$archs".\\n'
          '\\n'
          'lipo -info:\\n'
          '$lipoInfo',
        );
      }
    }
"""


def main() -> None:
    if not TARGET.is_file():
        return
    source = TARGET.read_text()
    if OLD in source:
        TARGET.write_text(source.replace(OLD, NEW, 1))
        SNAPSHOT.unlink(missing_ok=True)
        print('Flutter Darwin lipo compatibility updated')
    elif NEW not in source:
        raise SystemExit(f'Unexpected Flutter Darwin unpack source: {TARGET}')


if __name__ == '__main__':
    main()
