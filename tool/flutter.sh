#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
export PUB_CACHE="$ROOT/.toolchains/pub-cache"
export ANDROID_SDK_ROOT="$ROOT/.toolchains/android-sdk"
export ANDROID_HOME="$ANDROID_SDK_ROOT"

for candidate in "$ROOT/.toolchains/jdk17/"*/; do
  if [[ -d "$candidate" ]]; then
    export JAVA_HOME="${candidate%/}"
    break
  fi
done

if [[ -n "${JAVA_HOME:-}" ]]; then
  export PATH="$JAVA_HOME/bin:$ANDROID_SDK_ROOT/platform-tools:$PATH"
fi

HARMONY_TOOLS="$ROOT/.toolchains/harmony/command-line-tools"
if [[ -d "$HARMONY_TOOLS" ]]; then
  export TOOL_HOME="$HARMONY_TOOLS"
  export DEVECO_SDK_HOME="$HARMONY_TOOLS/sdk"
  export HOS_SDK_HOME="$DEVECO_SDK_HOME"
  export DEVECO_NODE_HOME="$HARMONY_TOOLS/tool/node"
  export NODE_HOME="$DEVECO_NODE_HOME"
  export PATH="$DEVECO_NODE_HOME:$HARMONY_TOOLS/bin:$PATH"
fi

FLUTTER="$ROOT/.toolchains/flutter/bin/flutter"
if [[ "${1:-}" == "oh" ]]; then
  python "$ROOT/tool/prepare_harmony_native.py"
  FLUTTER="$ROOT/.toolchains/flutter-oh/bin/flutter"
  shift
elif [[ "$(uname -s)" == "Darwin" ]]; then
  python3 "$ROOT/tool/prepare_ios_flutter.py"
fi

exec "$FLUTTER" "$@"
