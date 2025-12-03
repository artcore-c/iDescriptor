# Building iDescriptor for macOS 12-13

This guide explains how to build iDescriptor on macOS 12 (Monterey) and macOS 13 (Ventura) using MacPorts instead of Homebrew.

## Why This Fork Exists

The official iDescriptor only supports macOS 14+ (Sonoma) with Homebrew and Qt 6.7.2. This fork enables building on older macOS versions using:
- macOS 12.0+ deployment target
- MacPorts package manager
- Qt 6.5.3 (last version supporting macOS 12)

## Prerequisites

### 1. Install MacPorts

Download and install MacPorts from https://www.macports.org/install.php

### 2. Install Qt 6.5.3

**Important:** MacPorts Qt6 packages are broken on macOS 12. Use the official Qt installer instead.

1. Download: https://www.qt.io/download-qt-installer
2. Install Qt 6.5.3 to `~/Qt/6.5.3/macos/`
3. Select these modules:
   - macOS (base)
   - Qt Multimedia
   - Qt Location  
   - Qt Positioning
   - Qt Serial Port

### 3. Install MacPorts Dependencies
```bash
# Core dependencies
sudo port install cmake pkgconfig autoconf automake libtool

# GStreamer (for multimedia)
sudo port install gstreamer1 gstreamer1-gst-plugins-base \
  gstreamer1-gst-plugins-good gstreamer1-gst-plugins-bad \
  gstreamer1-gst-libav

# FFmpeg (video processing)
sudo port install ffmpeg

# Image libraries
sudo port install libjxl libheif

# iOS device libraries
sudo port install libimobiledevice libplist libusbmuxd \
  libirecovery libtatsu libimobiledevice-glue libusb

# Other dependencies
sudo port install pugixml qrencode curl openssl libzip libssh \
  create-dmg lxqt-build-tools
```

### 4. Build qtermwidget6 from Source

MacPorts only has Qt5 version, so we must build Qt6 version:
```bash
cd ~
git clone https://github.com/lxqt/qtermwidget.git
cd qtermwidget
git checkout 2.0.0

# Modify CMakeLists.txt to work with Qt 6.5.3
sed -i '' 's/QT_MINIMUM_VERSION "6.6.0"/QT_MINIMUM_VERSION "6.5.0"/' CMakeLists.txt
sed -i '' 's/LXQTBT_MINIMUM_VERSION "2.0.0"/LXQTBT_MINIMUM_VERSION "0.13.0"/' CMakeLists.txt
sed -i '' 's/lxqt2-build-tools/lxqt-build-tools/' CMakeLists.txt

# Build and install
mkdir build && cd build
cmake .. -DCMAKE_PREFIX_PATH=~/Qt/6.5.3/macos \
  -DCMAKE_INSTALL_PREFIX=/opt/local \
  -DCMAKE_BUILD_TYPE=Release
make -j$(sysctl -n hw.ncpu)
sudo make install
```

## Building iDescriptor

### 1. Clone the Repository
```bash
git clone --recursive https://github.com/artcore-c/iDescriptor.git
cd iDescriptor
git checkout macos12-support
```

### 2. Set Environment Variables
```bash
export CMAKE_PREFIX_PATH="$HOME/Qt/6.5.3/macos:/opt/local"
export PKG_CONFIG_PATH="/opt/local/lib/pkgconfig:/opt/local/libexec/ffmpeg8/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
```

### 3. Build
```bash
mkdir build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release -DRUN_CLANG_TIDY=OFF
cmake --build . --config Release -j$(sysctl -n hw.ncpu)
```

### 4. Create DMG (Optional)
```bash
cd ..
./scripts/deploy-dmg.sh x86_64 v0.1.0-macOS12
```

The DMG will be created at: `build/iDescriptor-v0.1.0-macOS12-Apple_Intel.dmg`

## Key Changes from Upstream

### CMakeLists.txt
- Line 13: `CMAKE_CXX_STANDARD 17` (was 20) - Qt 6.5.3 moc has issues parsing C++20 concepts
- Line 18: `CMAKE_OSX_DEPLOYMENT_TARGET "12.0"` (was "14.0")
- Lines 32-35: Changed all `/usr/local` paths to `/opt/local` (MacPorts location)

### scripts/deploy-dmg.sh
Complete rewrite for MacPorts:
- Replace `$(brew --prefix)` with `/opt/local`
- FFmpeg path: `/opt/local/libexec/ffmpeg8/lib/`
- Use wildcards for version-flexible library copying
- Compatible with MacPorts library structure

## Troubleshooting

### Qt frameworks not found
Make sure `CMAKE_PREFIX_PATH` includes your Qt installation:
```bash
export CMAKE_PREFIX_PATH="$HOME/Qt/6.5.3/macos:/opt/local"
```

### qtermwidget not found
Verify it's installed:
```bash
ls /opt/local/lib/libqtermwidget6*
```

### App crashes on launch
Run from terminal to see errors:
```bash
./build/iDescriptor.app/Contents/MacOS/iDescriptor
```

Usually caused by missing libraries. Run `deploy-dmg.sh` to bundle all dependencies.

## Testing

The built app has been tested on:
- macOS 12.7.6 (Monterey) - Intel

## License

Same as upstream iDescriptor project.
