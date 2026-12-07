#!/bin/sh

set -eu

ARCH=$(uname -m)
export ARCH
export OUTPATH=./dist
export ADD_HOOKS="self-updater.hook"
export UPINFO="gh-releases-zsync|${GITHUB_REPOSITORY%/*}|${GITHUB_REPOSITORY#*/}|latest|*$ARCH.AppImage.zsync"
export ICON=/usr/share/icons/hicolor/128x128/apps/describealaign.png
export DEPLOY_PYTHON=1
export USE_HOST_DRIVERS=1

# Deploy dependencies
quick-sharun \
	/usr/bin/describealaign \
	/usr/bin/ffmpeg         \
	/usr/bin/ffprobe        \
	/usr/lib/libgtk-3.so*   \
	/usr/lib/libwx_baseu*   \
	/usr/lib/libwx_gtk3u_core*

# Additional changes can be done in between here

# Turn AppDir into AppImage
quick-sharun --make-appimage

# Test the app for 12 seconds, if the test fails due to the app
# having issues running in the CI use --simple-test instead
quick-sharun --test ./dist/*.AppImage
