#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	python-wxpython         \
	python-numpy            \
	python-scipy            \
	python-matplotlib       \
	python-platformdirs     \
	python-natsort          \
	python-sortedcontainers \
	ffmpeg

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-common --prefer-nano ffmpeg-mini

echo "Installing python-ffmpeg-python..."
echo "---------------------------------------------------------------"
# its tests encode with libx264, which ffmpeg-mini does not ship
PRE_BUILD_CMDS="sed -i 's/^check()/check___disabled()/' PKGBUILD
		sed -i '/^checkdepends=(/,/^)/d' PKGBUILD" \
	make-aur-package python-ffmpeg-python
rm -rf ./python-ffmpeg-python

echo "Building describealaign..."
echo "---------------------------------------------------------------"
git clone https://github.com/matalvernaz/describealaign ./describealaign && (
	cd ./describealaign

	git fetch --tags origin
	TAG=$(git tag --sort=-v:refname | grep -vi 'rc\|preview\|alpha\|beta' | head -1)
	git checkout "$TAG"
	echo "${TAG#v}" > ~/version

	# use the ffmpeg the AppImage ships instead of having static_ffmpeg
	# download a second one on first run
	git apply ../patches/*.patch

	# upstream only ships a PyInstaller bundle and a pip install, so this is
	# what its /usr install looks like: the module plus its version file
	site_packages=$(python -c 'import sysconfig; print(sysconfig.get_path("purelib"))')
	install -Dm644 ./describealaign.py "$site_packages"/describealaign.py
	install -Dm644 ./version "$site_packages"/version

	# the icon the PyInstaller spec passes to EXE()/BUNDLE(), installed to the
	# hicolor dir the way a packaged application would
	install -Dm644 ./describealaign.png \
		/usr/share/icons/hicolor/128x128/apps/describealaign.png
)
rm -rf ./describealaign

# the guard matters: the GUI starts its combiner with multiprocessing, and
# Python 3.14 makes forkserver the default start method on Linux, which re-runs
# __main__ by path in the forkserver process. Without the guard that second run
# opens a second empty GUI window and then blocks in app.MainLoop(), so the
# forkserver never forks the worker and pressing Combine does nothing.
cat <<-'EOF' > /usr/bin/describealaign
#!/usr/bin/env python3
from describealaign import command_line_interface

if __name__ == "__main__":
  command_line_interface()
EOF
chmod 755 /usr/bin/describealaign
