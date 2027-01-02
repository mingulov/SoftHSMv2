#!/usr/bin/env bash
# build-crypto.sh NAME FOLDER: build one crypto library from source and install it in FOLDER.
# The versions, checksums and options are those of ci.yml.
set -euo pipefail

name=${1:?openssl35, openssl40, libressl or awslc}
prefix=${2:?folder to install in}
work=$(mktemp -d)
cd "$work"

# unpack URL SHA256
unpack() {
  curl --fail --silent --show-error --location --output archive "$1"
  echo "$2  archive" | sha256sum --check
  tar -xf archive --strip-components=1
}

# openssl VERSION SHA256
openssl() {
  unpack "https://github.com/openssl/openssl/releases/download/openssl-$1/openssl-$1.tar.gz" "$2"
  ./config shared zlib no-ssl3 no-weak-ssl-ciphers \
    --prefix="$prefix" --openssldir="$prefix" --libdir=lib > build.log
  make -j"$(nproc)" >> build.log
  make install_sw >> build.log
}

case "$name" in
  openssl35)
    openssl 3.5.10 809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03
    ;;
  openssl40)
    openssl 4.0.4 88224ea8adb1e1802465e2c9095decc7ab8b44b55b9bcf734745bfc2acfa4cd2
    ;;
  libressl)
    unpack https://ftp.openbsd.org/pub/OpenBSD/LibreSSL/libressl-4.4.1.tar.gz \
      290cdf1b53c086255dc302f118b98602a444e9ae6d11e9bfdd8c9b1b60aa3a22
    ./configure --prefix="$prefix" > build.log
    make -j"$(nproc)" >> build.log
    make install >> build.log
    ;;
  awslc)
    git clone --quiet --depth 1 --branch v5.2.0 https://github.com/aws/aws-lc.git source
    test "$(git -C source rev-parse HEAD)" = 683ebde4bf3bcc016a9a710ad6b49c0c91b59161
    cmake -S source -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo -DBUILD_SHARED_LIBS=ON \
      -DBUILD_TESTING=OFF -DCMAKE_INSTALL_PREFIX="$prefix" -DCMAKE_INSTALL_LIBDIR=lib > build.log
    cmake --build build --parallel "$(nproc)" >> build.log
    cmake --install build >> build.log
    ;;
  *)
    echo "Unknown library: $name" >&2
    exit 2
    ;;
esac
