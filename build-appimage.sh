#!/bin/bash
# Build S4LT AppImage for Linux/Steam Deck distribution
set -e

VERSION="0.8.10"
APP_NAME="S4LT"
ARCH="x86_64"
MAX_GLIBC="2.35"  # glibc of the base image in packaging/Dockerfile

cd "$(dirname "$(readlink -f "$0")")"

# Build inside the Ubuntu 22.04 container, whatever this machine runs. The
# bundled libraries come from the build system, and an AppImage built on a
# newer one crashes at startup on every older one.
if [ -z "${S4LT_BUILD_CONTAINER:-}" ]; then
    if ! command -v docker >/dev/null; then
        echo "ERROR: Docker is required to build the AppImage." >&2
        exit 1
    fi
    docker build -t s4lt-appimage-build packaging
    exec docker run --rm -v "$PWD:/src" \
        -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
        s4lt-appimage-build ./build-appimage.sh
fi

# Hand the build output back to the user who started the build
trap 'chown -R "${HOST_UID:-0}:${HOST_GID:-0}" build dist AppDir .venv-appimage s4lt.egg-info appimagetool-x86_64.AppImage 2>/dev/null || true' EXIT

echo "Building S4LT v${VERSION} AppImage..."

# Clean previous builds
rm -rf build dist AppDir

# Create virtual environment if not exists
if [ ! -d ".venv-appimage" ]; then
    echo "Creating virtual environment..."
    "${PYTHON:-python3}" -m venv .venv-appimage
fi

# Activate and install dependencies
source .venv-appimage/bin/activate
pip install --upgrade pip
pip install -e ".[dev]"

# Run tests first
echo "Running tests..."
pytest tests/ -v --tb=short || echo "Some tests failed, continuing build..."

# Build with PyInstaller
echo "Building with PyInstaller..."
pyinstaller s4lt.spec --clean --noconfirm

# Create AppDir structure
echo "Creating AppDir..."
mkdir -p AppDir/usr/bin
mkdir -p AppDir/usr/share/applications
mkdir -p AppDir/usr/share/icons/hicolor/256x256/apps
mkdir -p AppDir/usr/share/icons/hicolor/64x64/apps
mkdir -p AppDir/usr/share/icons/hicolor/32x32/apps

# Copy built application
cp -r dist/s4lt/* AppDir/usr/bin/

# Use the system's C++ runtime. The host's graphics drivers load it too, and on
# newer distributions they need a newer one than the build container has. With
# the bundled copy in the way, the app exits with "Could not initialize GLX".
rm -f AppDir/usr/bin/_internal/libstdc++.so.6 AppDir/usr/bin/_internal/libgcc_s.so.1

# Copy icons
cp assets/s4lt-icon.png AppDir/usr/share/icons/hicolor/256x256/apps/s4lt.png
cp assets/s4lt-icon-64.png AppDir/usr/share/icons/hicolor/64x64/apps/s4lt.png 2>/dev/null || cp assets/s4lt-icon.png AppDir/usr/share/icons/hicolor/64x64/apps/s4lt.png
cp assets/s4lt-icon-32.png AppDir/usr/share/icons/hicolor/32x32/apps/s4lt.png 2>/dev/null || cp assets/s4lt-icon.png AppDir/usr/share/icons/hicolor/32x32/apps/s4lt.png
cp assets/s4lt-icon.png AppDir/s4lt.png

# Create desktop file
cat > AppDir/usr/share/applications/s4lt.desktop << EOF
[Desktop Entry]
Type=Application
Name=S4LT
GenericName=Sims 4 Mod Manager
Comment=Manage your Sims 4 mods on Linux and Steam Deck
Exec=s4lt
Icon=s4lt
Terminal=false
Categories=Game;Utility;
Keywords=sims;sims4;mods;modding;steamdeck;
StartupWMClass=S4LT
EOF

# Copy desktop file to AppDir root
cp AppDir/usr/share/applications/s4lt.desktop AppDir/

# Create AppRun
cat > AppDir/AppRun << 'EOF'
#!/bin/bash
SELF=$(readlink -f "$0")
HERE=${SELF%/*}
export PATH="${HERE}/usr/bin:${PATH}"
export LD_LIBRARY_PATH="${HERE}/usr/lib:${LD_LIBRARY_PATH}"
export XDG_DATA_DIRS="${HERE}/usr/share:${XDG_DATA_DIRS}"
exec "${HERE}/usr/bin/s4lt" "$@"
EOF
chmod +x AppDir/AppRun

# Refuse to package anything that would not start on the oldest supported system
packaging/check-glibc.sh AppDir "$MAX_GLIBC"

# Download appimagetool if not present
if [ ! -f "appimagetool-x86_64.AppImage" ]; then
    echo "Downloading appimagetool..."
    wget -q "https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage"
    chmod +x appimagetool-x86_64.AppImage
fi

# Build AppImage
echo "Building AppImage..."
# Containers have no FUSE, so appimagetool has to extract itself to run
ARCH=$ARCH ./appimagetool-x86_64.AppImage --appimage-extract-and-run AppDir "dist/${APP_NAME}-${VERSION}-${ARCH}.AppImage"

echo ""
echo "Build complete!"
echo "AppImage: dist/${APP_NAME}-${VERSION}-${ARCH}.AppImage"
echo ""
echo "To test: ./dist/${APP_NAME}-${VERSION}-${ARCH}.AppImage"
