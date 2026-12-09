#!/bin/sh

set -eu

ARCH=$(uname -m)

echo "Installing package dependencies..."
echo "---------------------------------------------------------------"
pacman -Syu --noconfirm \
	cargo             \
	libxcursor        \
	libxi             \
	libxkbcommon      \
	libxkbcommon-x11

echo "Installing debloated packages..."
echo "---------------------------------------------------------------"
get-debloated-pkgs --add-opengl --prefer-nano

# Comment this out if you need an AUR package
make-aur-package zenity-rs-bin

# If the application needs to be manually built that has to be done down here
echo "Building photocraft..."
echo "---------------------------------------------------------------"
git clone https://github.com/storytold/photocraft.git ./photocraft && (
	cd ./photocraft

	TAG=$(git tag --sort=-v:refname | grep -vi 'rc\|alpha\|beta\|nightly' | head -1)
	git checkout "$TAG"
	echo "${TAG#v}" > ~/version

	# The AppImage is updated by its own package manager: drop the in-app release check, its
	# "update available" prompt and the self-update that would replace this build.
	git apply ../patches/0002-disable-update-checker.patch

	# Drop the host library check; the libraries are bundled (storytold/photocraft#1144)
	git apply ../patches/0001-drop-host-lib-check.patch

	export CARGO_PROFILE_RELEASE_LTO=thin
	export CARGO_PROFILE_RELEASE_PANIC=abort
	cargo build --locked --release -p photocraft -p photocraft-cli

	cp -v ./target/release/photocraft ./target/release/photocraft-cli /usr/bin
	chmod +x /usr/bin/photocraft /usr/bin/photocraft-cli
	cp -v ./packaging/linux/ai.storyteller.photocraft.desktop /usr/share/applications
	mkdir -p /usr/share/icons
	cp -rv ./assets/app-icon/hicolor /usr/share/icons
)
