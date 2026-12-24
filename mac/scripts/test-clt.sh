#!/bin/zsh
# Verificación para Macs que solo tienen Command Line Tools (sin Xcode.app).
# En un Mac con Xcode 26+ seleccionado (`sudo xcode-select -s /Applications/Xcode.app`) usa directamente:
#     swift test
#     ./build.sh --install
#
# ¿Por qué hace falta este script sin Xcode?
#   - Command Line Tools no incluye el plugin `SwiftUIMacros` (`@State`) ni `FoundationModelsMacros`.
#     (En este fork `AppleBrain` ya usa `DynamicGenerationSchema`, así que `TerpCore` no necesita macros de FoundationModels).
#   - `libTestingMacros.dylib` sí viene en Command Line Tools, pero SwiftPM no lo encuentra en `plugins/testing/` sin ayuda.
#
# Este script NO modifica `Package.swift`, `build.sh` ni los fuentes del repo:
#   1. Crea un paquete temporal con enlaces simbólicos a Sources/TerpCore y Tests/TerpCoreTests reales y corre `swift test`.
#   2. Con `--app`: además copia a un temporal la app cambiando solo `@State` por un wrapper local que envuelve `SwiftUI.State`,
#      y ejecuta `build.sh` tal cual (con `--install` si también pasas `--install`). Si usa `--install` con temp build, puedes borrar
#      después `/Applications/TerpPilot.app` si no quieres dejarlo instalado.
set -euo pipefail
cd "${0:A:h:h}"

do_app=0
do_install=0
for a in "$@"; do
  case "$a" in
    --app) do_app=1 ;;
    --install) do_app=1; do_install=1 ;;
    *) echo "Uso: $0 [--app] [--install]" >&2; exit 2 ;;
  esac
done

CLT=/Library/Developer/CommandLineTools
TM_LIB="$CLT/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib"
if [[ ! -f "$TM_LIB" ]]; then
  echo "No se encontró libTestingMacros.dylib en $TM_LIB" >&2
  exit 1
fi

SCRATCH="$(mktemp -d /tmp/terp-clt-tests.XXXXXX)"
trap 'rm -rf "$SCRATCH"' EXIT
mkdir -p "$SCRATCH/Sources" "$SCRATCH/Tests"
ln -s "$PWD/Sources/TerpCore" "$SCRATCH/Sources/TerpCore"
ln -s "$PWD/Tests/TerpCoreTests" "$SCRATCH/Tests/TerpCoreTests"
cat > "$SCRATCH/Package.swift" <<'EOF'
// swift-tools-version: 6.2
import PackageDescription
let package = Package(
    name: "TerpCoreCheck",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "TerpCore", swiftSettings: [.swiftLanguageMode(.v5)]),
        .testTarget(name: "TerpCoreTests", dependencies: ["TerpCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
EOF

echo "==> swift test (TerpCore + TerpCoreTests, fuentes reales por symlink)..."
(cd "$SCRATCH" && swift test -Xswiftc -load-plugin-library -Xswiftc "$TM_LIB")

if (( do_app )); then
  echo "==> build.sh release (con shim temporal de @State por falta de SwiftUIMacros en CLT)..."
  BT="$(mktemp -d /tmp/terp-clt-build.XXXXXX)"
  mkdir -p "$BT/mac"
  cp ../LICENSE ../NOTICE "$BT/"
  cp Package.swift build.sh "$BT/mac/"
  cp -r Support Tests Sources "$BT/mac/"
  for f in "$BT"/mac/Sources/TerpPilot/*.swift; do
    sed -i '' 's/@State /@StateShim /g' "$f"
  done
  cat > "$BT/mac/Sources/TerpPilot/StateShim.swift" <<'EOF'
import SwiftUI
@propertyWrapper struct StateShim<Value>: DynamicProperty {
    var storage: SwiftUI.State<Value>
    init(wrappedValue: Value) { storage = SwiftUI.State(wrappedValue: wrappedValue) }
    var wrappedValue: Value { get { storage.wrappedValue } nonmutating set { storage.wrappedValue = newValue } }
    var projectedValue: SwiftUI.Binding<Value> { storage.projectedValue }
}
EOF
  cmp "$BT/mac/Package.swift" Package.swift
  cmp "$BT/mac/build.sh" build.sh
  if (( do_install )); then
    (cd "$BT/mac" && ./build.sh --install)
  else
    (cd "$BT/mac" && ./build.sh)
  fi
  # Deja el .app compilado disponible en build/ del repo por si quieres inspeccionarlo (sin instalarlo si no pediste --install).
  rm -rf build/TerpPilot.app
  cp -R "$BT/mac/build/TerpPilot.app" build/TerpPilot.app
  rm -rf "$BT"
  echo "==> App compilada y firmada en mac/build/TerpPilot.app"
fi
