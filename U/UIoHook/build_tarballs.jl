# Note that this script can accept some limited command-line arguments, run
# `julia build_tarballs.jl --help` to see a usage message.
using BinaryBuilder, Pkg

name = "UIoHook"
version = v"1.2.2"

# Collection of sources required to complete build
sources = [
    GitSource("https://github.com/kwhat/libuiohook.git",
              "23acecfe207f8a8b5161bec97a8a6fd6ad0aea88"),
    DirectorySource("./bundled"),
]

# Bash recipe for building across all platforms
script = raw"""
# Clean up macOS resource fork files that break CMake
find /usr/share/cmake -name '._*' -delete 2>/dev/null || true

cd $WORKSPACE/srcdir/libuiohook

# Fix find_library(ADVAPI32) for MinGW cross-compilation
atomic_patch -p1 ${WORKSPACE}/srcdir/patches/mingw-advapi32.patch

mkdir build && cd build

cmake .. \
    -DCMAKE_INSTALL_PREFIX=${prefix} \
    -DCMAKE_TOOLCHAIN_FILE=${CMAKE_TARGET_TOOLCHAIN} \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_SHARED_LIBS=ON \
    -DBUILD_DEMO=OFF

cmake --build . --parallel ${nproc}
cmake --install .

install_license ../COPYING.md ../COPYING.LESSER.md
"""

# These are the platforms we will build for by default, unless further
# platforms are passed in on the command line
platforms = supported_platforms()

# The products that we will ensure are always built
products = [
    LibraryProduct("libuiohook", :libuiohook),
]

# Dependencies that must be installed before this package can be built
x11_platforms = filter(p -> Sys.islinux(p) || Sys.isfreebsd(p), platforms)

dependencies = [
    Dependency("Xorg_libX11_jll"; platforms=x11_platforms),
    Dependency("Xorg_libXt_jll"; platforms=x11_platforms),
    Dependency("Xorg_libXtst_jll"; platforms=x11_platforms),
    Dependency("Xorg_libXext_jll"; platforms=x11_platforms),
    Dependency("Xorg_libXinerama_jll"; platforms=x11_platforms),
    Dependency("Xorg_libxkbfile_jll"; platforms=x11_platforms),
    Dependency("xkbcommon_jll"; platforms=x11_platforms),
    BuildDependency("Xorg_xorgproto_jll"; platforms=x11_platforms),
]

# Build the tarballs, and possibly a `build.jl` as well.
build_tarballs(ARGS, name, version, sources, script, platforms, products, dependencies;
               julia_compat="1.6")
