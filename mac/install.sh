#!/bin/zsh
# Instalador CLI "todo en uno" de TerpPilot for Mac (fork con español es-CL / es-ES + inglés bilingüe).
#
# Hace todo desde la terminal, sin prompts bloqueantes y sin pedir sudo:
#   1. Verifica macOS (26+), Apple Silicon y el código del fork (o clona/actualiza con --repo).
#   2. Detecta toolchain: usa Xcode si tiene los plugins de macros; si solo hay Command Line Tools compila igual.
#   3. Corre los tests unitarios (380 tests) salvo que pases --skip-tests.
#   4. Compila release con build.sh (paquete .app, icono, entitlements y firma), sin tocar Package.swift ni build.sh.
#   5. Instala atómicamente en /Applications (o --prefix, o ~/Applications si /Applications no fuera escribible),
#      verificando codesign --strict y sin pisar otra app que no sea com.onlyterp.TerpPilot.
#   6. Pre-descarga el modelo de voz on-device en español (Speech/AssetInventory, SIN abrir micrófono ni pedir permiso de micrófono).
#   7. Deja pre-configurado el idioma inicial en settings.json SOLO si aún no existe (nunca pisa ajustes existentes).
#   8. Opcionalmente crea un DMG de cliente listo para entregar (--dmg) y, con --launch, abre la app al final.
#
# Seguridad: nunca concede permisos TCC (Accesibilidad, Micrófono, Grabación de pantalla) por el usuario, nunca desactiva
# Gatekeeper/SIP globalmente, nunca pide claves de API (se ingresan en Ajustes de la app y quedan en Keychain) y nunca abre el micrófono.
set -euo pipefail

SCRIPT_DIR="${0:A:h}"
LOCAL_MAC_DIR="$SCRIPT_DIR"

# ── Salida legible ─────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
  C_BOLD=$'\033[1m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_RED=$'\033[31m'; C_DIM=$'\033[2m'; C_RESET=$'\033[0m'
else
  C_BOLD=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_DIM=""; C_RESET=""
fi
step() { print; print -r -- "${C_BOLD}==> $*${C_RESET}" }
ok()   { print -r -- "${C_GREEN}  ✓ $*${C_RESET}" }
info() { print -r -- "  $*" }
warn() { print -r -- "${C_YELLOW}  Aviso: $*${C_RESET}" }
die()  { print -r -- "${C_RED}  Error: $*${C_RESET}" >&2; exit 1 }

usage() {
  cat <<'EOF'
Instalador CLI de TerpPilot for Mac — fork en español (es-CL por defecto, bilingüe con inglés)

USO:
  ./install.sh [opciones]
  ./install.sh --uninstall [--prefix DIR] [--purge-data]

OPCIONES:
  --locale ID          Idioma inicial si es la primera instalación: es-CL (defecto), es-ES o en-US.
                       No modifica settings.json si ya existe.
  --repo URL           URL git para clonar el fork si todavía no existe en --dir (o actualizarlo).
  --branch NOMBRE      Rama para --repo (por defecto: feat/spanish-support).
  --dir PATH           Carpeta raíz del repositorio (por defecto: este checkout si el script vive en él;
                       con --repo en cambio, $HOME/dev/TerpPilot).
  --prefix DIR         Carpeta destino donde instalar TerpPilot.app (por defecto: /Applications si es
                       escribible sin sudo; si no, $HOME/Applications).
  --skip-tests         No correr los tests unitarios antes de compilar.
  --skip-speech        No pre-descargar el modelo de voz on-device en español.
  --speech-timeout N   Máximo de segundos esperando descarga de voz (por defecto: 240).
  --dmg [RUTA]         Crea también un DMG de cliente (app + enlace a /Applications + LEEME-Instalar.txt).
                       Por defecto en <mac/build>/TerpPilot-es.dmg.
  --from-release OR/REPO   Instala el DMG precompilado del último Release de GitHub (sin Xcode, sin
                           compilar). También acepta una URL directa terminada en .dmg o file://.
                           Ideal para: curl -fsSL <raw>/mac/install.sh | zsh -s -- --from-release DUENO/REPO
  --launch             Abre TerpPilot.app al terminar. Por defecto no la abre (no toca UI ni micrófono).
  --help, -h           Muestra esta ayuda.

DESINSTALACIÓN:
  --uninstall          Cierra y quita TerpPilot.app del --prefix indicado. Conserva historial, notas y ajustes.
  --purge-data         Junto con --uninstall, borra también ~/Library/Application Support/TerpPilot.

EJEMPLOS:
  ./install.sh                              # Instala todo (tests, build, app, voz es-CL, locale es-CL)
  ./install.sh --locale es-ES --launch       # Instala, prefiere es-ES y abre la app al terminar
  ./install.sh --dmg                        # Además deja un DMG listo para entregar a otro Mac
  ./install.sh --repo https://github.com/USUARIO/TerpPilot.git --branch feat/spanish-support --dir ~/dev/TerpPilot
EOF
}

# ── Argumentos (sin lecturas interactivas) ─────────────────────────────────────
LOCALE="es-CL"
REPO_URL=""
BRANCH="feat/spanish-support"
SRC_DIR=""
PREFIX=""
SKIP_TESTS=0
SKIP_SPEECH=0
SPEECH_TIMEOUT=240
DMG=0
DMG_PATH=""
LAUNCH=0
FROM_RELEASE=""
UNINSTALL=0
PURGE_DATA=0

while (( $# > 0 )); do
  case "$1" in
    --locale)         (( $# >= 2 )) || die "--locale necesita un valor (es-CL, es-ES, en-US)"; LOCALE="$2"; shift 2 ;;
    --repo)           (( $# >= 2 )) || die "--repo necesita una URL"; REPO_URL="$2"; shift 2 ;;
    --branch)         (( $# >= 2 )) || die "--branch necesita una rama"; BRANCH="$2"; shift 2 ;;
    --dir)            (( $# >= 2 )) || die "--dir necesita una carpeta"; SRC_DIR="$2"; shift 2 ;;
    --prefix)         (( $# >= 2 )) || die "--prefix necesita una carpeta"; PREFIX="$2"; shift 2 ;;
    --skip-tests)     SKIP_TESTS=1; shift ;;
    --skip-speech)    SKIP_SPEECH=1; shift ;;
    --speech-timeout) (( $# >= 2 )) || die "--speech-timeout necesita segundos"; SPEECH_TIMEOUT="$2"; shift 2 ;;
    --dmg)
      DMG=1
      if (( $# >= 2 )) && [[ "$2" != -* ]]; then DMG_PATH="$2"; shift 2; else shift; fi ;;
    --launch)         LAUNCH=1; shift ;;
    --from-release)   (( $# >= 2 )) || die "--from-release necesita DUENO/REPO o una URL .dmg"; FROM_RELEASE="$2"; shift 2 ;;
    --uninstall)      UNINSTALL=1; shift ;;
    --purge-data)     PURGE_DATA=1; shift ;;
    -h|--help)        usage; exit 0 ;;
    *)                die "Opción desconocida: $1 (usa --help)" ;;
  esac
done

case "$LOCALE" in
  es-CL|es-ES|en-US) ;;
  es) LOCALE="es-CL" ;;
  es_ES|es_es) LOCALE="es-ES" ;;
  en|en_US|en-us) LOCALE="en-US" ;;
  *) die "Idioma no soportado: '$LOCALE'. Usa es-CL, es-ES o en-US." ;;
esac
[[ "$SPEECH_TIMEOUT" == <-> ]] || die "--speech-timeout debe ser un entero de segundos"

DATA_DIR="$HOME/Library/Application Support/TerpPilot"

# Prefijo destino por defecto: /Applications si admin puede escribir sin sudo; si no, ~/Applications.
if [[ -z "$PREFIX" ]]; then
  if [[ -w /Applications ]]; then PREFIX="/Applications"; else PREFIX="$HOME/Applications"; fi
fi
APP_DEST="$PREFIX/TerpPilot.app"

# ── Funciones compartidas de instalación atómica y configuración inicial ────────
seed_locale_once() {
  local settings_json="$DATA_DIR/settings.json"
  if [[ ! -e "$settings_json" ]]; then
    mkdir -p "$DATA_DIR"
    chmod 700 "$DATA_DIR" 2>/dev/null || true
    printf '{\n  "locale" : "%s"\n}\n' "$LOCALE" > "$settings_json"
    chmod 600 "$settings_json"
    ok "Idioma inicial pre-configurado en $LOCALE ($settings_json)"
  else
    info "Ya existía $settings_json: se conservaron tus ajustes previos sin tocarlos."
  fi
}

install_app_to_prefix() {
  local built_app="$1"
  [[ -x "$built_app/Contents/MacOS/TerpPilot" ]] || die "El .app está incompleto (falta binario principal)."
  /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$built_app/Contents/Info.plist" 2>/dev/null | grep -qx "com.onlyterp.TerpPilot" || die "Bundle identifier inesperado (no es com.onlyterp.TerpPilot)."
  codesign --verify --strict "$built_app" || die "La firma del .app no pasó codesign --verify --strict."
  mkdir -p "$PREFIX"
  if [[ -e "$APP_DEST" ]]; then
    local old_bid
    old_bid="$(defaults read "$APP_DEST/Contents/Info" CFBundleIdentifier 2>/dev/null || true)"
    [[ "$old_bid" == "com.onlyterp.TerpPilot" ]] || die "$APP_DEST ya existe y es otra aplicación ($old_bid). Nada fue reemplazado."
  fi
  local new_app="$PREFIX/.TerpPilot.new.app" old_app="$PREFIX/.TerpPilot.old.app"
  if [[ -e "$old_app" && ! -e "$APP_DEST" ]]; then mv "$old_app" "$APP_DEST"; fi
  rm -rf "$new_app" "$old_app"
  ditto "$built_app" "$new_app"
  codesign --verify --strict "$new_app" || { rm -rf "$new_app"; die "La copia a instalar no pasó codesign --verify --strict."; }
  if [[ -e "$APP_DEST" ]]; then mv "$APP_DEST" "$old_app"; fi
  if ! mv "$new_app" "$APP_DEST"; then
    [[ -e "$old_app" ]] && mv "$old_app" "$APP_DEST"
    die "No se pudo colocar $APP_DEST (revisado permiso de $PREFIX)."
  fi
  rm -rf "$old_app"
  codesign --verify --strict "$APP_DEST" || die "La app instalada no pasó verificación de firma."
  ok "Instalado y verificado en $APP_DEST"
}

install_release_dmg() {
  local spec="$1" url
  if [[ "$spec" == *"://"* ]]; then url="$spec"; else url="https://github.com/$spec/releases/latest/download/TerpPilot-es.dmg"; fi
  step "Descargando DMG precompilado desde $url"
  local dmg_tmp="$WORK_DIR/dl/TerpPilot-es.dmg" mnt="$WORK_DIR/mnt"
  mkdir -p "$WORK_DIR/dl" "$mnt"
  curl -fsSL --retry 3 --connect-timeout 20 -o "$dmg_tmp" "$url" || die "No se pudo descargar el DMG de $url (¿existe ya un Release publicado?)"
  info "Montando DMG en solo lectura..."
  hdiutil attach -nobrowse -readonly "$dmg_tmp" -mountpoint "$mnt" >"$WORK_DIR/hdiutil.log" 2>&1 || { cat "$WORK_DIR/hdiutil.log"; die "No se pudo montar el DMG."; }
  local detach_trap="hdiutil detach '$mnt' >/dev/null 2>&1 || diskutil eject '$mnt' >/dev/null 2>&1 || true"
  if [[ ! -d "$mnt/TerpPilot.app" ]]; then
    eval "$detach_trap"
    die "El DMG no contiene TerpPilot.app en la raíz."
  fi
  # Copiar a disco temporal antes de desmontar para no trabajar con el volumen montado
  local local_app="$WORK_DIR/staged-release/TerpPilot.app"
  mkdir -p "$WORK_DIR/staged-release"
  ditto "$mnt/TerpPilot.app" "$local_app"
  eval "$detach_trap"
  print -r -- "${C_BOLD}TerpPilot for Mac — Instalador CLI desde Release (sin compilar)${C_RESET}"
  install_app_to_prefix "$local_app"
  seed_locale_once
  print; print -r -- "${C_BOLD}${C_GREEN}Instalación completada desde Release.${C_RESET}"
  print -r -- "  App instalada : $APP_DEST"
  print -r -- "  Abrir ahora   : open \"$APP_DEST\""
  print -r -- "  Idioma        : es-CL / es-ES / en-US (Ajustes → Idioma). Atajo: ⌃⌥L"
  print -r -- "  Nota macOS    : al ser la primera vez que macOS la ejecuta, revisa Ajustes > Privacidad y seguridad"
  print -r -- "                  para aceptar Accesibilidad y Micrófono cuando TerpPilot te lo pida."
  if (( LAUNCH )); then open "$APP_DEST"; ok "Lanzado $APP_DEST"; fi
  exit 0
}

# ── Instalación directa desde Release precompilado ─────────────────────────────
if [[ -n "$FROM_RELEASE" ]]; then
  WORK_DIR_RELEASE="$(mktemp -d /tmp/terp-rel-install.XXXXXX)"
  WORK_DIR="$WORK_DIR_RELEASE"
  trap 'if [[ -n "${WORK_DIR:-}" && -d "$WORK_DIR" ]]; then rm -rf "$WORK_DIR"; fi' EXIT INT TERM
  install_release_dmg "$FROM_RELEASE"
fi

# ── Desinstalación ─────────────────────────────────────────────────────────────
if (( UNINSTALL )); then
  step "Desinstalando $APP_DEST"
  /usr/bin/osascript -e 'tell application id "com.onlyterp.TerpPilot" to quit' >/dev/null 2>&1 || true
  if [[ -e "$APP_DEST" ]]; then
    bid="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP_DEST/Contents/Info.plist" 2>/dev/null || true)"
    [[ "$bid" == "com.onlyterp.TerpPilot" ]] || die "$APP_DEST no es TerpPilot (bundle id '$bid'); no se borra."
    rm -rf "$APP_DEST"
    ok "Quitado $APP_DEST"
  else
    info "No estaba instalado en $APP_DEST."
  fi
  if (( PURGE_DATA )); then
    rm -rf "$DATA_DIR"
    warn "Borrados los datos de usuario en $DATA_DIR (historial, notas, temporizadores y ajustes)."
  else
    info "Datos del usuario conservados en $DATA_DIR (usa --purge-data junto con --uninstall para borrarlos)."
  fi
  exit 0
fi

# ── Limpieza de temporales ─────────────────────────────────────────────────────
WORK_DIR="$(mktemp -d /tmp/terp-install-cli.XXXXXX)"
cleanup() {
  if [[ -n "${WORK_DIR:-}" && -d "$WORK_DIR" ]]; then rm -rf "$WORK_DIR"; fi
}
trap 'cleanup; rm -rf "$PREFIX/.TerpPilot.new.app" "$PREFIX/.TerpPilot.old.app" 2>/dev/null || true' EXIT INT TERM

print -r -- "${C_BOLD}TerpPilot for Mac — Instalador CLI (fork español)${C_RESET}"
info "macOS $(sw_vers -productVersion) · $(uname -m) · destino: $APP_DEST"

# 1) Plataforma y fuentes ───────────────────────────────────────────────────────
step "[1/7] Verificando plataforma y código fuente"
[[ "$(uname -m)" == "arm64" ]] || die "TerpPilot for Mac necesita Apple Silicon (arm64); este Mac reporta $(uname -m)."
os_major="$(sw_vers -productVersion | cut -d. -f1)"
[[ "$os_major" == <-> && "$os_major" -ge 26 ]] || die "Se requiere macOS 26 o posterior (este Mac tiene $(sw_vers -productVersion))."
ok "macOS $(sw_vers -productVersion) en Apple Silicon"

MAC_DIR=""
if [[ -n "$REPO_URL" ]]; then
  [[ -n "$SRC_DIR" ]] || SRC_DIR="$HOME/dev/TerpPilot"
  if [[ ! -d "$SRC_DIR/.git" ]]; then
    info "Clonando $REPO_URL (rama $BRANCH) en $SRC_DIR..."
    mkdir -p "${SRC_DIR:h}"
    git clone --branch "$BRANCH" --single-branch "$REPO_URL" "$SRC_DIR" || die "No se pudo clonar $REPO_URL (rama $BRANCH)."
  else
    info "Usando checkout existente en $SRC_DIR; verificando rama $BRANCH..."
    git -C "$SRC_DIR" checkout "$BRANCH" || die "No existe la rama $BRANCH en $SRC_DIR."
    git -C "$SRC_DIR" pull --ff-only origin "$BRANCH" || warn "No se pudo hacer pull --ff-only; se compila el estado local de $BRANCH."
  fi
  [[ -f "$SRC_DIR/mac/Package.swift" ]] || die "El repo clonado no tiene mac/Package.swift"
  MAC_DIR="${SRC_DIR}/mac"
elif [[ -f "$LOCAL_MAC_DIR/Package.swift" ]]; then
  MAC_DIR="$LOCAL_MAC_DIR"
elif [[ -n "$SRC_DIR" ]]; then
  if [[ -f "$SRC_DIR/Package.swift" ]]; then MAC_DIR="${SRC_DIR%/}"; else MAC_DIR="${SRC_DIR%/}/mac"; fi
fi

[[ -n "$MAC_DIR" && -f "$MAC_DIR/Package.swift" ]] || die "No encontré mac/Package.swift. Ejecuta el script dentro del fork o pasa --dir /ruta/al/repo."
[[ -f "$MAC_DIR/Sources/TerpCore/Strings.swift" ]] || die "Este checkout no incluye el fork de español (falta Sources/TerpCore/Strings.swift). Cambia a la rama feat/spanish-support o usa --repo y --branch."
ok "Fuentes del fork en $MAC_DIR"

# Herramientas básicas
command -v swift >/dev/null || die "No se encontró swift. Instala Xcode 26+ o las Command Line Tools de macOS."
command -v git >/dev/null || die "No se encontró git."
SWIFT_VER="$(swift --version 2>/dev/null | head -n 1 || true)"
info "Compilador: $SWIFT_VER"

# ── Detección de toolchain (Xcode con SwiftUIMacros vs Command Line Tools) ─────
step "[2/7] Detectando toolchain Swift"
cat > "$WORK_DIR/probe.swift" <<'EOF'
import SwiftUI
struct ProbeView: View {
    @State private var n = 1
    var body: some View { Text("\(n)") }
}
EOF
XCODE_DEV=""
candidates=()
[[ -n "${DEVELOPER_DIR:-}" ]] && candidates+=("$DEVELOPER_DIR")
candidates+=(/Applications/Xcode.app/Contents/Developer(N))
for d in "${candidates[@]}"; do
  [[ -d "$d" ]] || continue
  if DEVELOPER_DIR="$d" xcrun swiftc -typecheck -target arm64-apple-macos26.0 "$WORK_DIR/probe.swift" >/dev/null 2>&1; then
    XCODE_DEV="$d"
    break
  fi
done
CLT_TM_LIB="/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing/libTestingMacros.dylib"
if [[ -n "$XCODE_DEV" ]]; then
  ok "Xcode completo disponible en $XCODE_DEV (compilación y tests nativos directos)"
else
  [[ -f "$CLT_TM_LIB" ]] || die "No hay Xcode con SwiftUIMacros ni libTestingMacros.dylib en Command Line Tools. Instala Xcode 26+ (App Store / Apple Developer) y repite."
  ok "Sin Xcode.app: usando modo Command Line Tools integrado (mismo código, sin macros de Xcode; Package.swift y build.sh intactos)"
fi

# 2) Tests unitarios ────────────────────────────────────────────────────────────
step "[3/7] Tests unitarios"
if (( SKIP_TESTS )); then
  warn "Tests omitidos por --skip-tests"
elif [[ -n "$XCODE_DEV" ]]; then
  info "Ejecutando swift test completo (nativo con Xcode)..."
  (cd "$MAC_DIR" && DEVELOPER_DIR="$XCODE_DEV" swift test) || die "Fallaron los tests unitarios (swift test). Instalación detenida."
  ok "Tests unitarios superados (swift test)"
else
  info "Ejecutando suite TerpCore + TerpCoreTests (fuentes reales por symlink + libTestingMacros.dylib)..."
  mkdir -p "$WORK_DIR/core-tests/Sources" "$WORK_DIR/core-tests/Tests"
  ln -s "$MAC_DIR/Sources/TerpCore" "$WORK_DIR/core-tests/Sources/TerpCore"
  ln -s "$MAC_DIR/Tests/TerpCoreTests" "$WORK_DIR/core-tests/Tests/TerpCoreTests"
  cat > "$WORK_DIR/core-tests/Package.swift" <<'EOF'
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
  (cd "$WORK_DIR/core-tests" && swift test -Xswiftc -load-plugin-library -Xswiftc "$CLT_TM_LIB") || die "Fallaron los tests unitarios de TerpCore. Instalación detenida."
  ok "Tests unitarios superados"
fi

# 3) Build release con build.sh ─────────────────────────────────────────────────
step "[4/7] Compilando TerpPilot.app en modo release"
BUILT_APP=""
if [[ -n "$XCODE_DEV" ]]; then
  (cd "$MAC_DIR" && DEVELOPER_DIR="$XCODE_DEV" ./build.sh) || die "Falló ./build.sh"
  BUILT_APP="$MAC_DIR/build/TerpPilot.app"
else
  # En CLT falta únicamente SwiftUIMacros (@State). Se copia a un temporal y ahí se sustituye @State por un
  # wrapper local que envuelve el mismo SwiftUI.State. Package.swift y build.sh se usan byte a byte idénticos.
  STAGE="$WORK_DIR/staging"
  mkdir -p "$STAGE/mac"
  cp "$(dirname "$MAC_DIR")/LICENSE" "$(dirname "$MAC_DIR")/NOTICE" "$STAGE/"
  cp "$MAC_DIR/Package.swift" "$MAC_DIR/build.sh" "$STAGE/mac/"
  cp -R "$MAC_DIR/Support" "$MAC_DIR/Tests" "$MAC_DIR/Sources" "$STAGE/mac/"
  # build.sh y Package.swift no deben depender de rutas fuera de la copia:
  for f in "$STAGE"/mac/Sources/TerpPilot/*.swift; do
    sed -i '' -e 's/@State /@StateShim /g' -e 's/@State$/@StateShim/g' "$f"
  done
  cat > "$STAGE/mac/Sources/TerpPilot/StateShim.swift" <<'EOF'
import SwiftUI
@propertyWrapper struct StateShim<Value>: DynamicProperty {
    var storage: SwiftUI.State<Value>
    init(wrappedValue: Value) { storage = SwiftUI.State(wrappedValue: wrappedValue) }
    var wrappedValue: Value { get { storage.wrappedValue } nonmutating set { storage.wrappedValue = newValue } }
    var projectedValue: SwiftUI.Binding<Value> { storage.projectedValue }
}
EOF
  cmp "$STAGE/mac/Package.swift" "$MAC_DIR/Package.swift" >/dev/null || die "Package.swift alterado en staging"
  cmp "$STAGE/mac/build.sh" "$MAC_DIR/build.sh" >/dev/null || die "build.sh alterado en staging"
  info "Compilando release (swift build -c release + icono + codesign vía build.sh)..."
  (cd "$STAGE/mac" && ./build.sh) || die "Falló la compilación release con build.sh"
  BUILT_APP="$STAGE/mac/build/TerpPilot.app"
  # Dejar también una copia del .app compilado en mac/build/ del checkout para inspección
  mkdir -p "$MAC_DIR/build"
  rm -rf "$MAC_DIR/build/TerpPilot.app"
  ditto "$BUILT_APP" "$MAC_DIR/build/TerpPilot.app"
fi

[[ -x "$BUILT_APP/Contents/MacOS/TerpPilot" ]] || die "El .app compilado está incompleto (falta binario principal)."
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$BUILT_APP/Contents/Info.plist" 2>/dev/null | grep -qx "com.onlyterp.TerpPilot" || die "Bundle identifier inesperado en el .app compilado."
codesign --verify --strict "$BUILT_APP" || die "La firma del .app compilado no pasó codesign --verify --strict."
ok "TerpPilot.app compilado y firma verificada"

# 4) Instalación atómica (misma estrategia segura que build.sh --install) ─────────
step "[5/7] Instalando en $APP_DEST"
install_app_to_prefix "$BUILT_APP"

# 5) Modelo de voz on-device en español (sin micrófono) ──────────────────────────
step "[6/7] Modelo de voz on-device en español y voces TTS"
if (( SKIP_SPEECH )); then
  warn "Pre-descarga de modelo de voz omitida por --skip-speech (macOS la pedirá al primer uso)"
else
  mkdir -p "$WORK_DIR/speech"
  cat > "$WORK_DIR/speech/main.swift" <<'EOF'
import Foundation
import Speech

let lang = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "es-CL"
let candidates: [String] = lang == "en-US" ? ["en-US", "en"] : (lang == "es-ES" ? ["es-ES", "es-CL", "es"] : ["es-CL", "es-ES", "es"])
guard SpeechTranscriber.isAvailable else {
    print("SpeechTranscriber no está disponible en este Mac; TerpPilot seguirá sin crashear y mostrará aviso al hablar.")
    exit(0)
}
var found = false
for c in candidates {
    if let l = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: c)) {
        found = true
        print("Locale soportado: \(l.identifier) (solicitado \(c))")
        let t = SpeechTranscriber(locale: l, transcriptionOptions: [], reportingOptions: [], attributeOptions: [])
        do {
            if let req = try await AssetInventory.assetInstallationRequest(supporting: [t]) {
                print("Descargando modelo on-device (sin abrir micrófono)...")
                try await req.downloadAndInstall()
            }
            let st = await AssetInventory.status(forModules: [t])
            print("Estado del modelo on-device: \(String(describing: st))")
        } catch {
            print("Advertencia: macOS no completó la descarga automática del modelo: \(error.localizedDescription)")
        }
        break
    } else {
        print("Locale \(c) aún sin modelo soportado por SpeechTranscriber; probando siguiente candidato...")
    }
}
if !found { print("Advertencia: ningún locale de respaldo tuvo modelo on-device listo. TerpPilot lo avisará en la UI y seguirá funcionando para escribir.") }
exit(0)
EOF
  if xcrun swiftc -O -target arm64-apple-macos26.0 "$WORK_DIR/speech/main.swift" -o "$WORK_DIR/speech/speech-prep" 2>"$WORK_DIR/speech/compile.log"; then
    # Límite de tiempo duro para nunca colgar la instalación si la red tarda
    "$WORK_DIR/speech/speech-prep" "$LOCALE" > "$WORK_DIR/speech/out.log" 2>&1 &
    spid=$!
    waited=0
    while kill -0 "$spid" 2>/dev/null && (( waited < SPEECH_TIMEOUT )); do
      sleep 1; (( waited += 1 ))
    done
    if kill -0 "$spid" 2>/dev/null; then
      kill "$spid" 2>/dev/null || true; sleep 1; kill -9 "$spid" 2>/dev/null || true
      warn "La descarga del modelo de voz superó ${SPEECH_TIMEOUT}s y se detuvo (no bloquea la instalación). macOS la completará bajo demanda."
      sed 's/^/     /' "$WORK_DIR/speech/out.log" || true
    else
      wait "$spid" || true
      sed 's/^/  /' "$WORK_DIR/speech/out.log"
    fi
  else
    warn "No se pudo compilar el asistente de descarga de voz (macOS descargará el modelo al primer uso)."
    sed 's/^/     /' "$WORK_DIR/speech/compile.log" | head -n 10 || true
  fi
fi
# Voces TTS instaladas (solo lectura, no habla): `say -v '?'` lista y termina.
tts_es="$(/usr/bin/say -v '?' 2>/dev/null | grep -c 'es_' || true)"
tts_es="${tts_es//[^0-9]/}"
if [[ "${tts_es:-0}" -gt 0 ]]; then
  ok "Voces del sistema en español detectadas: $tts_es"
else
  warn "No se detectaron voces TTS en español instaladas. Se pueden descargar en Ajustes del Sistema → Accesibilidad → Contenido hablado → Voces."
fi

# 6) Idioma inicial persistente (solo primera vez) ───────────────────────────────
SETTINGS_JSON="$DATA_DIR/settings.json"
seed_locale_once

# 7) DMG de cliente opcional y arranque ──────────────────────────────────────────
if (( DMG )); then
  step "Empaquetando DMG de cliente"
  [[ -n "$DMG_PATH" ]] || DMG_PATH="$MAC_DIR/build/TerpPilot-es.dmg"
  mkdir -p "${DMG_PATH:h}"
  DMG_STAGE="$WORK_DIR/dmg-stage"
  mkdir -p "$DMG_STAGE"
  ditto "$BUILT_APP" "$DMG_STAGE/TerpPilot.app"
  ln -s /Applications "$DMG_STAGE/Applications"
  cat > "$DMG_STAGE/LEEME-Instalar.txt" <<EOF
TerpPilot for Mac — Fork en español (es-CL / es-ES / en-US, bilingüe con inglés)
=============================================================================

Requisitos: Mac con Apple Silicon (M1 o posterior) y macOS 26 o más reciente.

Instalación manual (sin compilar):
  1. Arrastra TerpPilot.app a la carpeta Aplicaciones (icono de la derecha).
  2. Ábrela desde Aplicaciones. Si macOS avisa que la app no está notarizada porque
     se descargó por internet, abre Ajustes del Sistema > Privacidad y seguridad,
     baja hasta Seguridad y pulsa "Abrir de todos modos" (u Opción-clic en Abrir).
  3. En el primer arranque TerpPilot te guía en 3 permisos: Accesibilidad y Micrófono
     (obligatorios para leer y pulsar botones y oírte), y qué cerebro usar
     (Apple Intelligence sin cuentas, modelo local o Claude/ChatGPT/Gemini).
     TerpPilot nunca abre el micrófono fuera de una llamada tuya.

Idioma:
  - Por defecto arranca en español de Chile (es-CL).
  - Cambia en Ajustes > Idioma entre Español (Chile), Español (España) e English (US).
  - Los comandos rápidos y los guardrails de seguridad funcionan en español e inglés,
    aunque los botones de otras apps estén en inglés.

Requisito para compilar desde código fuente (no necesario para este DMG):
  Xcode 26+ o Command Line Tools (con ./install.sh el script hace todo solo).
EOF
  rm -f "$DMG_PATH"
  hdiutil create -quiet -ov -volname "TerpPilot Español" -srcfolder "$DMG_STAGE" -format UDZO "$DMG_PATH" || die "Falló hdiutil create para el DMG"
  hdiutil verify "$DMG_PATH" >/dev/null || die "El DMG creado no pasó hdiutil verify"
  ok "DMG de cliente creado y verificado: $DMG_PATH"
fi

if (( LAUNCH )); then
  step "Abriendo TerpPilot"
  open "$APP_DEST"
  ok "Lanzado $APP_DEST (sigue la guía inicial para Accesibilidad y Micrófono; TerpPilot nunca concede permisos por ti)."
fi

print; print -r -- "${C_BOLD}${C_GREEN}Instalación completada.${C_RESET}"
actual_loc="$(plutil -extract locale raw -o - "$SETTINGS_JSON" 2>/dev/null || true)"
idioma_nota="${actual_loc:-$LOCALE} (config en $SETTINGS_JSON)"
cat <<EOF

  App instalada : $APP_DEST
  Idioma        : $idioma_nota
  Idiomas voz   : es-CL / es-ES (fallback es automático con aviso en UI si falta modelo on-device)
  Atajo hablar  : ⌃⌥L para hablar; di «detente» o «alto» para parar (o Escape dos veces)
  Cambiar idioma: Ajustes de TerpPilot → Idioma (es-CL, es-ES, en-US)
  Abrir ahora   : open "$APP_DEST"
                  (o pasa --launch la próxima vez que ejecutes este script)
  Desinstalar   : "$SCRIPT_DIR/install.sh" --uninstall --prefix "$PREFIX"
EOF
