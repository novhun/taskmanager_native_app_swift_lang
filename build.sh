#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_PATH="$SCRIPT_DIR/Task Flow.xcodeproj"
SCHEME="Task Flow"
CONFIGURATION="Release"
APP_NAME="Task Flow"
DISPLAY_NAME="TaskFlow"
ARTIFACT_NAME="TaskFlow"

BUILD_DIR="$SCRIPT_DIR/build"
OUTPUT_DIR="$BUILD_DIR/dist"
DERIVED_DATA_PATH="$BUILD_DIR/DerivedData"
ARCHIVE_PATH="$BUILD_DIR/Archive/${ARTIFACT_NAME}.xcarchive"
EXPORT_DIR="$BUILD_DIR/export"

FORMAT="all"          # all | dmg | pkg | app
ARCH_MODE="universal" # universal | arm64 | x86_64
SIGN_IDENTITY=""      # auto-detect Developer ID, fallback to "-" (ad-hoc)
PKG_SIGN_IDENTITY=""  # optional Developer ID Installer
FORCE_ADHOC=false
CLEAN_BUILD=false
SKIP_BUILD=false
OPEN_OUTPUT=false
RUN_APP=false

log() {
    printf '[build.sh] %s\n' "$*"
}

die() {
    printf '[build.sh] ERROR: %s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'EOF'
Usage: ./build.sh [options]

Build TaskFlow ("Task Flow.app") for macOS and package it as a .dmg and/or .pkg.

Options:
  --format <dmg|pkg|all|app>   Output format to produce (default: all)
  --dmg                        Build .dmg only
  --pkg                        Build .pkg only
  --app-only, --build-only     Build .app archive only (skip .dmg and .pkg)
  --skip-build                 Reuse existing exported .app and only package installers
  --configuration <cfg>        Xcode build configuration: Release or Debug (default: Release)
  --arch <universal|arm64|x86_64>
                               Target macOS architecture(s) (default: universal)
  --identity <name-or-hash>    Code signing identity for .app and .dmg
  --pkg-identity <name-or-hash>
                               Installer signing identity (e.g. "Developer ID Installer: ...")
  --adhoc                      Force ad-hoc code signing ("-")
  --output-dir <path>          Output directory for installers (default: ./build/dist)
  --clean                      Remove ./build before building
  --open                       Reveal output directory in Finder when finished
  --run                        Launch the built Task Flow.app after building
  -h, --help                   Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --format)
            [[ $# -ge 2 ]] || die "Missing value for --format"
            FORMAT="$2"
            shift 2
            ;;
        --dmg)
            FORMAT="dmg"
            shift
            ;;
        --pkg)
            FORMAT="pkg"
            shift
            ;;
        --app-only|--build-only)
            FORMAT="app"
            shift
            ;;
        --skip-build)
            SKIP_BUILD=true
            shift
            ;;
        --configuration)
            [[ $# -ge 2 ]] || die "Missing value for --configuration"
            CONFIGURATION="$2"
            shift 2
            ;;
        --arch)
            [[ $# -ge 2 ]] || die "Missing value for --arch"
            ARCH_MODE="$2"
            shift 2
            ;;
        --identity)
            [[ $# -ge 2 ]] || die "Missing value for --identity"
            SIGN_IDENTITY="$2"
            shift 2
            ;;
        --pkg-identity)
            [[ $# -ge 2 ]] || die "Missing value for --pkg-identity"
            PKG_SIGN_IDENTITY="$2"
            shift 2
            ;;
        --adhoc)
            FORCE_ADHOC=true
            shift
            ;;
        --output-dir)
            [[ $# -ge 2 ]] || die "Missing value for --output-dir"
            OUTPUT_DIR="$2"
            shift 2
            ;;
        --clean)
            CLEAN_BUILD=true
            shift
            ;;
        --open)
            OPEN_OUTPUT=true
            shift
            ;;
        --run)
            RUN_APP=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "Unknown option: $1 (use --help for usage)"
            ;;
    esac
done

case "$FORMAT" in
    all|dmg|pkg|app) ;;
    *) die "Unsupported --format '$FORMAT'. Expected: all, dmg, pkg, or app." ;;
esac

case "$ARCH_MODE" in
    universal)
        XCODE_ARCHS="arm64 x86_64"
        DIST_ARCH_LIST="arm64,x86_64"
        ;;
    arm64)
        XCODE_ARCHS="arm64"
        DIST_ARCH_LIST="arm64"
        ;;
    x86_64)
        XCODE_ARCHS="x86_64"
        DIST_ARCH_LIST="x86_64"
        ;;
    *)
        die "Unsupported --arch '$ARCH_MODE'. Expected: universal, arm64, or x86_64."
        ;;
esac

[[ -d "$PROJECT_PATH" ]] || die "Xcode project not found at: $PROJECT_PATH"
command -v xcodebuild >/dev/null 2>&1 || die "xcodebuild is required (install Xcode)."

if [[ "$CLEAN_BUILD" == true ]]; then
    log "Cleaning $BUILD_DIR..."
    rm -rf "$BUILD_DIR"
fi

mkdir -p "$BUILD_DIR" "$OUTPUT_DIR" "$EXPORT_DIR"

resolve_signing_identity() {
    if [[ "$FORCE_ADHOC" == true ]]; then
        SIGN_IDENTITY="-"
        return
    fi

    if [[ -n "$SIGN_IDENTITY" ]]; then
        return
    fi

    local detected=""
    detected="$(security find-identity -v -p codesigning 2>/dev/null \
        | sed -n 's/.*"\(Developer ID Application:[^"]*\)".*/\1/p' \
        | head -n 1 || true)"

    if [[ -n "$detected" ]]; then
        SIGN_IDENTITY="$detected"
    else
        SIGN_IDENTITY="-"
    fi
}

resolve_pkg_signing_identity() {
    if [[ -n "$PKG_SIGN_IDENTITY" || "$FORCE_ADHOC" == true ]]; then
        return
    fi

    local detected=""
    detected="$(security find-identity -v -p basic 2>/dev/null \
        | sed -n 's/.*"\(Developer ID Installer:[^"]*\)".*/\1/p' \
        | head -n 1 || true)"

    if [[ -n "$detected" ]]; then
        PKG_SIGN_IDENTITY="$detected"
    fi
}

EXPORTED_APP="$EXPORT_DIR/${APP_NAME}.app"

if [[ "$SKIP_BUILD" == false ]]; then
    resolve_signing_identity

    log "Building macOS archive ($CONFIGURATION, arch: $ARCH_MODE)..."
    if [[ "$SIGN_IDENTITY" == "-" ]]; then
        log "Code signing: ad-hoc (-)"
    else
        log "Code signing: $SIGN_IDENTITY"
    fi

    rm -rf "$ARCHIVE_PATH" "$EXPORTED_APP"

    XCODEBUILD_ARGS=(
        -project "$PROJECT_PATH"
        -scheme "$SCHEME"
        -configuration "$CONFIGURATION"
        -destination "generic/platform=macOS"
        -derivedDataPath "$DERIVED_DATA_PATH"
        -archivePath "$ARCHIVE_PATH"
        ARCHS="$XCODE_ARCHS"
        ONLY_ACTIVE_ARCH=NO
        ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon
        ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME=AccentColor
        INFOPLIST_KEY_LSApplicationCategoryType="public.app-category.productivity"
        OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -disable-sandbox'
        CODE_SIGN_STYLE=Manual
        CODE_SIGN_IDENTITY="$SIGN_IDENTITY"
    )

    if [[ "$SIGN_IDENTITY" == "-" ]]; then
        XCODEBUILD_ARGS+=(
            DEVELOPMENT_TEAM=""
        )
    else
        XCODEBUILD_ARGS+=(
            ENABLE_HARDENED_RUNTIME=YES
        )
        if [[ "$SIGN_IDENTITY" == *"Developer ID"* ]]; then
            XCODEBUILD_ARGS+=(OTHER_CODE_SIGN_FLAGS="--timestamp")
        fi
    fi

    xcodebuild "${XCODEBUILD_ARGS[@]}" archive

    ARCHIVED_APP="$ARCHIVE_PATH/Products/Applications/${APP_NAME}.app"
    [[ -d "$ARCHIVED_APP" ]] || die "Archived app bundle missing at: $ARCHIVED_APP"

    log "Exporting app bundle to $EXPORTED_APP..."
    ditto "$ARCHIVED_APP" "$EXPORTED_APP"

    log "Verifying app bundle signature..."
    codesign --verify --deep --strict --verbose=2 "$EXPORTED_APP"
else
    [[ -d "$EXPORTED_APP" ]] || die "--skip-build specified, but no app found at: $EXPORTED_APP"
    resolve_signing_identity
    log "Reusing existing app bundle at $EXPORTED_APP"
fi

INFO_PLIST="$EXPORTED_APP/Contents/Info.plist"
[[ -f "$INFO_PLIST" ]] || die "Info.plist not found at: $INFO_PLIST"

APP_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO_PLIST" 2>/dev/null || echo '1.0')"
APP_BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$INFO_PLIST" 2>/dev/null || echo '1')"
BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$INFO_PLIST" 2>/dev/null || echo 'devplaceholder.JBA6OITE.Task-Flow')"
MIN_MACOS="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$INFO_PLIST" 2>/dev/null || echo '26.0')"

log "App metadata: version=$APP_VERSION ($APP_BUILD), bundle_id=$BUNDLE_ID, min_macos=$MIN_MACOS"

VERSION_TAG="${APP_VERSION}"
if [[ "$ARCH_MODE" == "universal" ]]; then
    TARGET_SUFFIX="macOS"
else
    TARGET_SUFFIX="macOS-${ARCH_MODE}"
fi

DMG_PATH="$OUTPUT_DIR/${ARTIFACT_NAME}-${VERSION_TAG}-${TARGET_SUFFIX}.dmg"
PKG_PATH="$OUTPUT_DIR/${ARTIFACT_NAME}-${VERSION_TAG}-${TARGET_SUFFIX}.pkg"

create_dmg() {
    command -v hdiutil >/dev/null 2>&1 || die "hdiutil is required to create .dmg"

    local stage_dir="$BUILD_DIR/dmg-staging"
    local temp_dmg="$BUILD_DIR/${ARTIFACT_NAME}-temp.dmg"
    rm -rf "$stage_dir" "$temp_dmg" "$DMG_PATH"
    mkdir -p "$stage_dir"

    log "Staging DMG contents..."
    ditto "$EXPORTED_APP" "$stage_dir/${APP_NAME}.app"
    ln -s /Applications "$stage_dir/Applications"

    log "Creating compressed DMG at $DMG_PATH..."
    hdiutil create \
        -volname "$DISPLAY_NAME" \
        -srcfolder "$stage_dir" \
        -ov \
        -format UDZO \
        -imagekey zlib-level=9 \
        "$DMG_PATH"

    if [[ "$SIGN_IDENTITY" != "-" ]]; then
        log "Signing DMG with $SIGN_IDENTITY..."
        if [[ "$SIGN_IDENTITY" == *"Developer ID"* ]]; then
            codesign --force --sign "$SIGN_IDENTITY" --timestamp "$DMG_PATH"
        else
            codesign --force --sign "$SIGN_IDENTITY" "$DMG_PATH"
        fi
    fi

    log "Verifying DMG..."
    hdiutil verify "$DMG_PATH"
    rm -rf "$stage_dir" "$temp_dmg"
}

create_pkg() {
    command -v pkgbuild >/dev/null 2>&1 || die "pkgbuild is required to create .pkg"
    command -v productbuild >/dev/null 2>&1 || die "productbuild is required to create .pkg"

    resolve_pkg_signing_identity

    local pkg_work="$BUILD_DIR/pkg-staging"
    local root_dir="$pkg_work/root"
    local comp_plist="$pkg_work/components.plist"
    local comp_pkg_name="${ARTIFACT_NAME}-component.pkg"
    local comp_pkg="$pkg_work/$comp_pkg_name"
    local dist_xml="$pkg_work/distribution.xml"

    rm -rf "$pkg_work" "$PKG_PATH"
    mkdir -p "$root_dir/Applications"

    log "Staging PKG root..."
    ditto "$EXPORTED_APP" "$root_dir/Applications/${APP_NAME}.app"

    # Analyze staging root and disable BundleIsRelocatable so macOS Installer
    # always installs cleanly to /Applications/Task Flow.app.
    COPYFILE_DISABLE=1 pkgbuild --analyze --root "$root_dir" "$comp_plist"
    if /usr/libexec/PlistBuddy -c 'Print :0:BundleIsRelocatable' "$comp_plist" >/dev/null 2>&1; then
        /usr/libexec/PlistBuddy -c 'Set :0:BundleIsRelocatable false' "$comp_plist"
    fi

    log "Building component package..."
    COPYFILE_DISABLE=1 pkgbuild \
        --root "$root_dir" \
        --component-plist "$comp_plist" \
        --identifier "$BUNDLE_ID" \
        --version "$APP_VERSION" \
        --install-location "/" \
        "$comp_pkg"

    cat > "$dist_xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
    <title>${DISPLAY_NAME} ${APP_VERSION}</title>
    <options customize="never" require-scripts="false" hostArchitectures="${DIST_ARCH_LIST}"/>
    <domains enable_localSystem="true" enable_anywhere="false" enable_currentUserHome="false"/>
    <volume-check>
        <allowed-os-versions>
            <os-version min="${MIN_MACOS}"/>
        </allowed-os-versions>
    </volume-check>
    <choices-outline>
        <line choice="default">
            <line choice="${BUNDLE_ID}"/>
        </line>
    </choices-outline>
    <choice id="default"/>
    <choice id="${BUNDLE_ID}" visible="false">
        <pkg-ref id="${BUNDLE_ID}"/>
    </choice>
    <pkg-ref id="${BUNDLE_ID}" version="${APP_VERSION}" onConclusion="none">${comp_pkg_name}</pkg-ref>
</installer-gui-script>
EOF

    local productbuild_args=(
        --distribution "$dist_xml"
        --package-path "$pkg_work"
    )

    if [[ -n "$PKG_SIGN_IDENTITY" ]]; then
        log "Signing PKG with $PKG_SIGN_IDENTITY..."
        productbuild_args+=(--sign "$PKG_SIGN_IDENTITY")
    fi

    productbuild_args+=("$PKG_PATH")

    log "Building product installer PKG at $PKG_PATH..."
    COPYFILE_DISABLE=1 productbuild "${productbuild_args[@]}"
    rm -rf "$pkg_work"
}

if [[ "$FORMAT" == "all" || "$FORMAT" == "dmg" ]]; then
    create_dmg
fi

if [[ "$FORMAT" == "all" || "$FORMAT" == "pkg" ]]; then
    create_pkg
fi

log "Build complete!"
log "  App : $EXPORTED_APP"
if [[ "$FORMAT" == "all" || "$FORMAT" == "dmg" ]]; then
    log "  DMG : $DMG_PATH ($(du -h "$DMG_PATH" | awk '{print $1}'))"
fi
if [[ "$FORMAT" == "all" || "$FORMAT" == "pkg" ]]; then
    log "  PKG : $PKG_PATH ($(du -h "$PKG_PATH" | awk '{print $1}'))"
fi

if [[ "$RUN_APP" == true ]]; then
    log "Launching $EXPORTED_APP..."
    open "$EXPORTED_APP"
fi

if [[ "$OPEN_OUTPUT" == true ]]; then
    open "$OUTPUT_DIR"
fi
