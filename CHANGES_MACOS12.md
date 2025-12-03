# macOS 12-13 Support Changes

## Summary

This fork enables iDescriptor to build and run on macOS 12 (Monterey) and 13 (Ventura) using MacPorts instead of Homebrew.

## Modified Files

### 1. CMakeLists.txt

**Line 13:** C++ Standard
```cmake
# Before:
set(CMAKE_CXX_STANDARD 20)

# After:
set(CMAKE_CXX_STANDARD 17)
```
*Reason:* Qt 6.5.3's moc has issues parsing C++20 concepts in macOS 12 SDK headers

**Line 18:** Deployment Target
```cmake
# Before:
set(CMAKE_OSX_DEPLOYMENT_TARGET "14.0")

# After:
set(CMAKE_OSX_DEPLOYMENT_TARGET "12.0")
```
*Reason:* Enable macOS 12+ support

**Lines 32-35:** Library Paths
```cmake
# Before:
set(OPENSSL_ROOT_DIR "/usr/local/opt/openssl@3")
set(CURL_LIBRARY "/usr/local/opt/curl/lib/libcurl.dylib")
set(CMAKE_PREFIX_PATH "/usr/local/opt/ffmpeg")
list(APPEND CMAKE_PREFIX_PATH "/usr/local/opt/curl")

# After:
set(OPENSSL_ROOT_DIR "/opt/local")
set(CURL_LIBRARY "/opt/local/lib/libcurl.dylib")
set(CMAKE_PREFIX_PATH "/opt/local/libexec/ffmpeg8")
list(APPEND CMAKE_PREFIX_PATH "/opt/local")
```
*Reason:* MacPorts uses `/opt/local` instead of Homebrew's `/usr/local`

### 2. scripts/deploy-dmg.sh

**Complete rewrite** to support MacPorts:

Key changes:
Replace all `$(brew --prefix)` with `/opt/local`
FFmpeg libraries from `/opt/local/libexec/ffmpeg8/lib/`
Version-flexible library copying using wildcards
Remove Homebrew-specific library path logic
Adapt to MacPorts library structure

## Additional Build Requirements

### External Dependencies

**Qt 6.5.3** - Must use official installer
MacPorts Qt6 packages are broken on macOS 12
Install to `~/Qt/6.5.3/macos/`
Qt 6.5.3 is last version supporting macOS 12

**qtermwidget6** - Build from source
MacPorts only has Qt5 version
Clone from https://github.com/lxqt/qtermwidget.git
Tag 2.0.0 with modified version requirements
Install to `/opt/local`

### MacPorts Packages

All other dependencies available via MacPorts:
libimobiledevice suite (2.7.0+)
GStreamer 1.x
FFmpeg 8
Image libraries (libjxl, libheif)
Build tools (cmake, lxqt-build-tools)

## Files NOT Modified

These files remain unchanged from upstream:
`.github/workflows/build-macos.yml` - GitHub Actions still use macOS 14+ runners
`src/platform/macos.mm` - All APIs compatible with macOS 10.x+
`src/platform/macos.h` - No OS version-specific code
`resources.qrc` - Platform-agnostic

## Testing Status

Builds successfully on macOS 12.7 (Monterey) Intel
App launches and runs
DMG creation works
All Qt frameworks properly bundled 
All MacPorts libraries properly bundled

## Future Considerations

Test on macOS 13 (Ventura)
Test on Apple Silicon (may need ARM build adjustments)
Consider adding CI workflow for macOS 12-13
Monitor upstream for features requiring macOS 14+
