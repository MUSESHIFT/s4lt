# Build environment for the S4LT AppImage.
#
# PyInstaller bundles libpython and system libraries from the machine it runs
# on, and those only start on systems with the same glibc or a newer one. So
# the base image sets the oldest distribution the AppImage supports:
# Ubuntu 22.04 has glibc 2.35. Moving to a newer base drops older systems.
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# python3.11-dev provides the shared libpython that PyInstaller bundles.
# The libraries after it are what the Qt and WebEngine wheels load at runtime.
# They have to be installed here for PyInstaller to pick them up.
RUN apt-get update && apt-get install -y --no-install-recommends \
        binutils ca-certificates file wget \
        python3.11 python3.11-dev python3.11-venv \
        libasound2 libcups2 libdbus-1-3 libegl1 libfontconfig1 libgl1 libglib2.0-0 \
        libnspr4 libnss3 libpulse-mainloop-glib0 libpulse0 \
        libx11-xcb1 libxcomposite1 libxcursor1 libxdamage1 libxi6 \
        libxkbcommon-x11-0 libxkbfile1 libxrandr2 libxtst6 \
        libxcb-cursor0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 \
        libxcb-render-util0 libxcb-shape0 libxcb-util1 libxcb-xinerama0 libxcb-xkb1 \
    && rm -rf /var/lib/apt/lists/*

ENV S4LT_BUILD_CONTAINER=1 PYTHON=python3.11
WORKDIR /src
