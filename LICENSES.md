# Licenses

An overview, not legal advice. The license texts themselves decide.

## In the programs you build

| Part | License | Text |
|---|---|---|
| musl | MIT | `sources/musl-1.2.6/COPYRIGHT` |
| libX11, libXext, libXrender, libXau, libXdmcp, X headers | MIT/X11 style | `COPYING` in `sources/x11-libs/*` |
| libXt, libXmu, libXaw, libXpm, libSM, libICE, only with `add-xt.sh` | MIT/X11 style | `COPYING` in `sources/xt-libs/*` |
| zlib, only with `-lz` | zlib | `sources/zlib-1.2.5/README` |
| libgcc | GPL-2 with an exception: linking it in does not put your program under the GPL | in the gcc sources |

These allow closed and open programs alike, but the texts have to go along with
what you distribute. The finished toolchain has them in `licenses/`.

The kernel headers (`linux/`, `asm/`, `sound/` ...) are GPL-2, with a note at the top
of `sources/linux-headers-2.6.25.16/COPYING` that programs using the kernel through
normal system calls are not covered.

## In this repository

| Part | License |
|---|---|
| `build.sh`, `add-xt.sh`, `config.site`, `patches/xt/nosession.c`, documentation | zlib, `LICENSE` |
| `patches/gcc`, `patches/binutils` | as gcc and binutils: GPL-2 or later, or the license of the file changed |
| `patches/musl` | MIT, as musl |
| `patches/x11`, `patches/x11-quiet`, `patches/xt/*.patch` | as the X libraries: MIT/X11 style |
| `sources/*` | their own, see above |

The build tools in `sources/x11-libs` and `sources/xt-libs` (`configure`, `ltmain.sh`, `config.guess` ...) are
from the GNU autotools, with their usual exceptions.

## If you pass on the finished toolchain

gcc and binutils are under the GPL. Whoever gets the compiled toolchain must be
able to get the sources as well: this repository together with
`gcc-3.4.3.tar.bz2` and `binutils-2.19.1.tar.bz2`. The simplest is to put those two
files next to the binary, in the same release. Use the binutils file from
ftp.gnu.org: it is from August 2011 and has some source files that were missing in
the first one from 2009.
