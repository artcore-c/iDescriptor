#!/bin/bash

set -euo pipefail

ARCH="${1:-x86_64}"
VERSION="${2:-dev}"
BUILD_DIR="build"
APP_PATH="${BUILD_DIR}/iDescriptor.app"

echo "Deploying iDescriptor DMG for ${ARCH} architecture (version: ${VERSION})"

# Determine the platform-specific suffix for the DMG name based on architecture
PLATFORM_SUFFIX=""
if [ "${ARCH}" == "x86_64" ]; then
  PLATFORM_SUFFIX="Apple_Intel"
elif [ "${ARCH}" == "arm64" ]; then
  PLATFORM_SUFFIX="Apple_Silicon"
else
  echo "Error: Unsupported architecture '${ARCH}'."
  exit 1
fi

# Ensure the app exists
if [ ! -d "${APP_PATH}" ]; then
  echo "Error: ${APP_PATH} not found."
  exit 1
fi

# MacPorts prefix (default installation location)
MACPORTS_PREFIX="/opt/local"

GST_PLUGIN_DIR="${APP_PATH}/Contents/Frameworks/gstreamer"
mkdir -p "${GST_PLUGIN_DIR}"

PLUGINS=(
  "libgstapp"
  "libgstaudioconvert"
  "libgstautodetect"
  "libgstavi"
  "libgstcoreelements"
  "libgstlevel"
  "libgstlibav"
  "libgstosxaudio"
  "libgstplayback"
  "libgstvolume"
)

# Copy GStreamer plugins
for plugin in "${PLUGINS[@]}"; do
  cp "${MACPORTS_PREFIX}/lib/gstreamer-1.0/${plugin}.dylib" "${GST_PLUGIN_DIR}/"
done

# Copy gst-plugin-scanner
cp "${MACPORTS_PREFIX}/libexec/gstreamer-1.0/gst-plugin-scanner" "${APP_PATH}/Contents/Frameworks/"

# Bundle libjxl_cms
# For some reason libjxl_cms is not bundled by macdeployqt, so we do it manually
# Using wildcard to handle version variations (0.11.0, 0.11.1, etc.)
LIBJXL_CMS=$(ls "${MACPORTS_PREFIX}"/lib/libjxl_cms.*.dylib 2>/dev/null | head -n 1)
if [ -n "${LIBJXL_CMS}" ]; then
  LIBJXL_FILENAME=$(basename "${LIBJXL_CMS}")
  cp "${LIBJXL_CMS}" "${APP_PATH}/Contents/Frameworks/"
  install_name_tool -id "@rpath/${LIBJXL_FILENAME}" "${APP_PATH}/Contents/Frameworks/${LIBJXL_FILENAME}"
  echo "✓ Bundled ${LIBJXL_FILENAME}"
else
  echo "⚠ Warning: libjxl_cms not found in ${MACPORTS_PREFIX}/lib"
fi

# Add RPATH to main executable
install_name_tool -add_rpath "@executable_path/../Frameworks" "${APP_PATH}/Contents/MacOS/iDescriptor"

# Copy GStreamer + GLib core libraries
GST_LIBS=(
  "libgstreamer-1.0.0.dylib"
  "libgstbase-1.0.0.dylib"
  "libgstaudio-1.0.0.dylib"
  "libgstvideo-1.0.0.dylib"
  "libgstapp-1.0.0.dylib"
  "libgstpbutils-1.0.0.dylib"
  "libgsttag-1.0.0.dylib"
  "libgstriff-1.0.0.dylib"
  "libgstcodecparsers-1.0.0.dylib"
  "libgstrtp-1.0.0.dylib"
  "libgstsdp-1.0.0.dylib"
  "libglib-2.0.0.dylib"
  "libgobject-2.0.0.dylib"
  "libgmodule-2.0.0.dylib"
  "libgio-2.0.0.dylib"
  "libgthread-2.0.0.dylib"
)

FRAMEWORKS_DIR="${APP_PATH}/Contents/Frameworks"

for lib in "${GST_LIBS[@]}"; do
  if [ -f "${MACPORTS_PREFIX}/lib/${lib}" ]; then
    cp "${MACPORTS_PREFIX}/lib/${lib}" "${FRAMEWORKS_DIR}/"
    install_name_tool -id "@rpath/${lib}" "${FRAMEWORKS_DIR}/${lib}"
    echo "✓ Copied and fixed ID for ${lib}"
  else
    echo "⚠ Warning: ${lib} not found"
  fi
done

# Copy FFmpeg libavfilter (using wildcard for version flexibility)
AVFILTER_LIBS=$(ls "${MACPORTS_PREFIX}"/lib/libavfilter.*.dylib 2>/dev/null)
if [ -n "${AVFILTER_LIBS}" ]; then
  cp ${AVFILTER_LIBS} "${FRAMEWORKS_DIR}/"
  echo "✓ Copied FFmpeg libavfilter"
else
  echo "⚠ Warning: libavfilter not found"
fi

macdeployqt "${APP_PATH}" -qmldir=qml -verbose=2

DMG_NAME="iDescriptor-${VERSION}-${PLATFORM_SUFFIX}.dmg"

create-dmg \
  --volname "iDescriptor" \
  --volicon "resources/icons/app-icon/icon.icns" \
  --window-pos 200 120 \
  --window-size 600 400 \
  --icon-size 100 \
  --icon "iDescriptor.app" 175 190 \
  --hide-extension "iDescriptor.app" \
  --app-drop-link 425 190 \
  "${BUILD_DIR}/${DMG_NAME}" \
  "${APP_PATH}"

echo "✓ Successfully created ${DMG_NAME}"