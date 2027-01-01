# i386-musl-kit

One script that builds a small cross compiler for **static i386 Linux programs**,
with everything a plain X11 program needs. The result is one folder that can be
put anywhere: no chroot, nothing installed in the system.

- gcc 3.4.3 (C only), binutils 2.19.1, [musl](https://musl.libc.org) 1.2.6
- libX11 1.0.3, made much smaller, with libXext, libXrender and zlib
- Optional: [Xt, Xaw, Xmu and Xpm](#xt-and-xaw) for older X programs
- About 3 minutes to build, with a current gcc or with itself
- Built with itself, the compiler is static too and runs on any x86 Linux

Why gcc 3.4? It is fast, it makes small code, and the programs run on anything
from an old 32-bit machine to a current 64-bit desktop.

| Static program, stripped | Size |
|---|---|
| Empty `main()` | 3 KB |
| Opens an X display | 70 KB |
| [xfileselect](https://github.com/realgraybox/xfileselect), a file dialog | 129 KB |
| [tinyplayx](https://github.com/realgraybox/tinyplayx), a music player | 183 KB |
| [tinyvid](https://github.com/realgraybox/tinyvid), a video player with codecs | 920 KB |

## Build

    git clone https://github.com/realgraybox/i386-musl-kit
    cd i386-musl-kit
    ./build.sh                      # makes ./i386-musl

gcc and binutils are fetched from ftp.gnu.org and checked. Without a network,
put `gcc-3.4.3.tar.bz2` and `binutils-2.19.1.tar.bz2` in `sources/` first. All
other sources are here.

You need a C compiler, make, patch, tar, bzip2, bison, flex, pkg-config and perl.

For a compiler that is static itself, build a second time with the first one:

    mv work work.1                  # or remove it
    HOSTCC=$PWD/i386-musl/bin/i386-musl-gcc ./build.sh $PWD/static/i386-musl

| Setting | |
|---|---|
| `TINY=yes` | the small libX11 (default) |
| `TINY=xkb` | the same with the `Xkb...` functions, 9 to 17 KB more |
| `TINY=no` | the full libX11, about 520 KB more in every X program |
| `QUIET=yes` | no X error messages, up to 20 KB less |
| `HOSTCC=...` | the compiler that builds the toolchain |
| `JOBS=4` | parallel make |

## Use

    export PATH=/path/i386-musl/bin:$PATH
    make CC=i386-musl-gcc

[USAGE](USAGE) has the rest: flags for small programs, `configure`, adding
libraries. It is also in the finished folder, as README.

## Xt and Xaw

For programs that use the X toolkit, a second script adds libXt, libXmu, libXaw
(the Athena widgets), libXpm, libSM and libICE to the finished toolchain. It takes
less than a minute and downloads nothing.

    ./add-xt.sh                     # or: ./add-xt.sh /path/i386-musl

libSM and libICE are only needed to talk to the session manager of a desktop.
Normally a small stand-in takes their place, which saves 58 to 72 KB in every
program. `SESSION=yes ./add-xt.sh` builds the real ones.

| Static program, stripped | Size |
|---|---|
| A window with one Xaw button | 424 KB |
| [chimera](https://github.com/realgraybox/chimera-1.70p1_reborn), a web browser | 791 KB |

## The small libX11

A normal static libX11 adds more than 500 KB to every program, mostly locale
tables and input methods. [100-tiny.patch](patches/x11/100-tiny.patch) leaves out
what small programs rarely use. The keyboard still works as it should: AltGr
(`@`, `{`), dead keys, Caps Lock, several layouts and `setxkbmap` while the program
runs. This was compared with the full library, key by key. So does `ssh -X`.

What is gone: input methods, locales and font sets (text from the keyboard is
Latin-1), DNS and IPv6 for `DISPLAY`, and a few more. [USAGE](USAGE) has the list.

## Limits

- C only. gcc 3.4 knows C99, but not C11 or newer.
- i386 only.
- **libX11, libXext and libXrender are from 2006** and do not have the security
  fixes made since. They trust the X server: do not connect to one you do not
  trust. The libraries from `add-xt.sh` are current ones.
- musl has its known fixes up to November 2026 for qsort (CVE-2026-40200), iconv
  (CVE-2026-6042), number parsing and DNS as patches.
- zlib 1.2.5 is from 2010 and also has known bugs that were fixed later. For
  files from strangers, use a newer one: put it in the sysroot, see USAGE.

## What is where

    build.sh              the script
    add-xt.sh             adds Xt, Xaw, Xmu, Xpm, SM and ICE
    config.site           answers for old configure scripts
    patches/binutils      objcopy: an empty section from /dev/null
    patches/gcc           from Buildroot; 900-musl.patch is new
    patches/musl          1xx: help for old programs; 2xx: fixes from musl's git
    patches/x11           the small libX11
    patches/x11-quiet     for QUIET=yes
    patches/xt            for add-xt.sh, with the stand-in for SM and ICE
    sources               see sources/README.md

## Credits and license

The idea for the small libX11, and the first version of it for XFree86, are by
M. Glargaard. The build script and the patches here were written by Claude, an AI
model by Anthropic, for M. Glargaard. The older gcc patches come from the
[Buildroot](https://buildroot.org) and uClibc projects.

The script and the documentation are under the zlib [license](LICENSE). The rest
has its own licenses: see [LICENSES.md](LICENSES.md), also for what goes into the
programs you build.
