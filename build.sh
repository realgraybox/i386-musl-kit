#!/bin/sh
# build.sh [PREFIX] - a small cross compiler for static i386 programs:
# gcc 3.4.3 (C only), binutils 2.19.1, musl 1.2.6, libX11, libXext, libXrender, zlib
#
# PREFIX is where it is installed (default: ./i386-musl).  The directory can be
# moved afterwards.  It must not exist yet.
#
# HOSTCC=...  the compiler that builds the toolchain.  With a static compiler
#             (the finished toolchain itself, for example) the result is static
#             as well and runs on every x86 Linux:
#                 HOSTCC=/path/i386-musl/bin/i386-musl-gcc ./build.sh /new/path
# JOBS=...    make -j
# TINY=yes    (default) small libX11, see USAGE
#     =xkb    the same with the XKB functions (Xkb...), 9 to 17 kb more
#     =no     the full libX11, about 520 kb more in every program
# QUIET=yes   leave out the X error messages (up to 20 kb, not with TINY=no)
#
# CHECK=no    use other gcc and binutils files than the released ones
#
# Needs: a C compiler, make, patch, tar, bzip2, bison, flex, pkg-config, perl,
#        and wget when gcc and binutils are not in sources/ yet.
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX=${1:-$HERE/i386-musl}
HOSTCC=${HOSTCC:-gcc}
JOBS=${JOBS:-2}
TINY=${TINY:-yes}
case $TINY in yes|xkb|no) ;; *) echo "TINY must be yes, xkb or no" >&2; exit 1;; esac

T=i386-musl-linux-gnu		# "musl" is in the vendor field: old config.sub knows that
BINUTILS=binutils-2.19.1
GCC=gcc-3.4.3
MUSL=musl-1.2.6
ZLIB=zlib-1.2.5
SRC=$HERE/sources
W=$HERE/work

die() { echo "build.sh: $*" >&2; exit 1; }
[ -e "$PREFIX" ] && die "$PREFIX already exists"
[ -e "$W" ] && die "$W exists from an earlier build - remove it first"
for p in make patch tar bzip2 bison flex pkg-config perl; do
	command -v $p > /dev/null 2>&1 || die "$p is missing"
done

# gcc and binutils are not in this repository: use the files in sources/ or get
# them.  Only the released files are accepted (CHECK=no: any file).
get() {	# file url
	wget -O "$SRC/$1.part" "$2/$1" || die "cannot get $1, put it in $SRC"
	mv "$SRC/$1.part" "$SRC/$1"
}
check() {	# file sum-program accepted-sum...
	[ "$CHECK" = no ] && return 0
	f=$1; prog=$2; shift 2
	command -v $prog > /dev/null 2>&1 || { echo "no $prog, $f is not checked"; return 0; }
	sum=$($prog < "$SRC/$f" | cut -d' ' -f1)
	for ok in "$@"; do
		[ "$sum" = "$ok" ] && return 0
	done
	die "$SRC/$f is not a released file.
Its $prog is $sum
Remove it to download it again, or use CHECK=no if you know that it is right."
}
[ -f "$SRC/$BINUTILS.tar.bz2" ] || get $BINUTILS.tar.bz2 https://ftp.gnu.org/gnu/binutils
# two released files have this name: ftp.gnu.org has the one from August 2011, with
# some source files that were missing (also called 2.19.1a), other places have the
# first one from February 2009
check $BINUTILS.tar.bz2 sha256sum \
	2dbd2c554b70d915c5b32fcfd401d03afcbf202529059c7a80af3993885ad1c2 \
	3e8225b4d7ace0a2039de752e11fd6922d3b89a7259a292c347391c4788739f6
[ -f "$SRC/$GCC.tar.bz2" ] || get $GCC.tar.bz2 https://ftp.gnu.org/gnu/gcc/$GCC
check $GCC.tar.bz2 md5sum e744b30c834360fccac41eb7269a3011

mkdir -p "$W/bin" "$PREFIX"
PREFIX=$(cd "$PREFIX" && pwd)
SYS=$PREFIX/$T/sysroot
LOG=$W/log
mkdir -p "$LOG" "$SYS/usr/include" "$SYS/usr/lib"

# run a step, with its output in a log file
step() {	# name command...
	n=$1; shift
	echo "$n"
	# (set -e has no effect inside "command || ...", so do it this way)
	set +e
	( set -e; "$@" ) > "$LOG/$n.log" 2>&1
	r=$?
	set -e
	[ $r = 0 ] || { tail -n 20 "$LOG/$n.log"; die "$n failed, see $LOG/$n.log"; }
}

# the manuals are not needed, so neither is texinfo
cat > "$W/bin/makeinfo" <<'EOF'
#!/bin/sh
case "$*" in *--version*) echo "makeinfo (GNU texinfo) 4.7"; exit 0;; esac
while [ $# -gt 0 ]; do
	case $1 in
		-o) : > "$2"; exit 0;;
		--output=*) : > "${1#*=}"; exit 0;;
	esac
	shift
done
EOF
chmod 755 "$W/bin/makeinfo"
export PATH="$W/bin:$PREFIX/bin:$PATH"
unset CFLAGS CPPFLAGS LDFLAGS CC AR RANLIB CONFIG_SITE C_INCLUDE_PATH CPATH LIBRARY_PATH \
	PKG_CONFIG PKG_CONFIG_PATH

# old sources, maybe a new compiler
HOSTFLAGS="-O2"
echo 'int main(void) { return 0; }' > "$W/t.c"
for f in -std=gnu89 -fgnu89-inline -fcommon -fno-strict-aliasing -w; do
	$HOSTCC $f -c "$W/t.c" -o "$W/t.o" > /dev/null 2>&1 && HOSTFLAGS="$HOSTFLAGS $f"
done
# the toolchain is an i386 or x86_64 program
case $($HOSTCC -dumpmachine) in
	x86_64*) H=x86_64-pc-linux-gnu;;
	*) H=i486-pc-linux-gnu;;
esac
echo "building with: $HOSTCC $HOSTFLAGS ($H)"

unpack() {
	cd "$W"
	for a in $BINUTILS.tar.bz2 $GCC.tar.bz2; do bzip2 -dc "$SRC/$a" | tar xf -; done
	cp -R "$SRC/$MUSL" "$SRC/$ZLIB" "$SRC/x11-libs" .
	# git does not keep file times.  Without this order, make would want to run
	# autoconf and automake.
	find x11-libs -type f -exec touch -t 202601010000 {} +
	find x11-libs -name aclocal.m4 -exec touch -t 202601010001 {} +
	find x11-libs \( -name configure -o -name Makefile.in -o -name '*.h.in' \) \
		-exec touch -t 202601010002 {} +
	for p in "$HERE"/patches/binutils/*.patch; do patch -d $BINUTILS -p1 < "$p"; done
	for p in "$HERE"/patches/gcc/*.patch; do patch -d $GCC -p1 < "$p"; done
	for p in "$HERE"/patches/musl/*.patch; do patch -d $MUSL -p1 < "$p"; done
}
step 1-unpack unpack

tiny() {
	cd "$W/x11-libs/X11"
	patch -p1 < "$HERE/patches/x11/100-tiny.patch"
	[ "$QUIET" != yes ] || patch -p1 < "$HERE/patches/x11-quiet/110-no-messages.patch"
}
KEYNAMES=
if [ $TINY != no ]; then
	step 1-tiny tiny
	KEYNAMES=KEYSYMDEF=$W/x11-libs/X11/src/util/tinyksymdef.h
fi

binutils() {
	mkdir "$W/b-binutils"; cd "$W/b-binutils"
	CC=$HOSTCC CFLAGS=$HOSTFLAGS "$W/$BINUTILS/configure" --prefix="$PREFIX" \
		--build=$H --host=$H --target=$T --with-sysroot="$SYS" \
		--disable-nls --disable-werror --disable-shared
	make -j$JOBS
	make install
}
step 2-binutils binutils

headers() {
	make -C "$W/$MUSL" ARCH=i386 prefix="$SYS/usr" install-headers
	# musl has some of these itself: keep those
	cd "$SRC"/linux-headers-*
	find . -name '*.h' | while read f; do
		[ -f "$SYS/usr/include/$f" ] && continue
		mkdir -p "$SYS/usr/include/$(dirname "$f")"
		cp "$f" "$SYS/usr/include/$f"
	done
}
step 3-headers headers

compiler() {
	mkdir "$W/b-gcc"; cd "$W/b-gcc"
	CC=$HOSTCC CFLAGS=$HOSTFLAGS "$W/$GCC/configure" --prefix="$PREFIX" \
		--build=$H --host=$H --target=$T --with-sysroot="$SYS" \
		--enable-languages=c --disable-shared --disable-nls --disable-multilib \
		--enable-target-optspace --with-gnu-ld --with-gnu-as
	make -j$JOBS CFLAGS="$HOSTFLAGS" all-gcc
	make install-gcc
}
step 4-gcc compiler

libc() {
	cd "$W/$MUSL"
	CC=$T-gcc AR=$T-ar RANLIB=$T-ranlib ./configure --target=i386-linux-musl \
		--prefix=/usr --disable-shared --disable-gcc-wrapper --enable-optimize=size
	make -j$JOBS AR=$T-ar RANLIB=$T-ranlib
	make DESTDIR="$SYS" install
}
step 5-musl libc

# ---- libraries, installed with the C library so that -lX11 just works ----
export CFLAGS="-Os -fomit-frame-pointer -ffunction-sections -fdata-sections"
export CC=$T-gcc AR=$T-ar RANLIB=$T-ranlib

zlib() {
	cd "$W/$ZLIB"
	./configure --static --prefix=/usr
	make AR="$T-ar rc" RANLIB=$T-ranlib libz.a
	cp libz.a "$SYS/usr/lib"
	cp zlib.h zconf.h "$SYS/usr/include"
}
step 6-zlib zlib

xlib() {	# directory [configure options]
	cd "$W/x11-libs/$1"; shift
	PKG_CONFIG_SYSROOT_DIR="$SYS" \
	PKG_CONFIG_LIBDIR="$SYS/usr/lib/pkgconfig:$SYS/usr/share/pkgconfig" \
	CONFIG_SITE="$HERE/config.site" ./configure --prefix=/usr --build=$H --host=$T \
		--disable-shared --enable-static "$@"
	make -j$JOBS $KEYNAMES
	make DESTDIR="$SYS" $KEYNAMES install
	# libtool files hold build paths and are not needed for static libraries
	rm -f "$SYS"/usr/lib/*.la
}
for m in xproto xextproto kbproto inputproto bigfont bigreqs xcmisc xtrans renderproto Xau Xdmcp; do
	step 7-$m xlib $m
done
XOPT=
if [ $TINY != no ]; then
	CFLAGS="$CFLAGS -DTINY"
	XOPT="--disable-ipv6"
	export ac_cv_lib_Xdmcp_XdmcpWrap=no	# no XDM-AUTHORIZATION-1
fi
[ $TINY != yes ] || XOPT="$XOPT --disable-xkb"
step 7-X11 xlib X11 --without-xcb --disable-xf86bigfont --disable-loadable-i18n \
	--disable-loadable-xcursor --enable-malloc0returnsnull=no $XOPT
CFLAGS=${CFLAGS% -DTINY}
step 7-Xext xlib Xext --enable-malloc0returnsnull=no
step 7-Xrender xlib Xrender --enable-malloc0returnsnull=no

# libX11 calls libXau and libXdmcp: put them inside, so that -lX11 is enough
merge() {
	cd "$SYS/usr/lib"
	mv libX11.a "$W/libX11-only.a"
	printf 'CREATE libX11.a\nADDLIB %s\nADDLIB libXau.a\nADDLIB libXdmcp.a\nSAVE\nEND\n' \
		"$W/libX11-only.a" | $T-ar -M
	$T-ranlib libX11.a
	# this libX11 does not use xcb; an empty library for makefiles that name it
	$T-ar rc libxcb.a
}
step 7-merge merge

finish() {
	cd "$PREFIX/bin"
	for f in $T-*; do ln -s $f i386-musl-${f#$T-}; done
	[ -e i386-musl-cc ] || ln -s $T-gcc i386-musl-cc
	for f in "$PREFIX"/bin/$T-* "$PREFIX"/$T/bin/* "$PREFIX"/libexec/gcc/$T/3.4.3/c*; do
		strip "$f" || $T-strip "$f" || true
	done
	rm -rf "$PREFIX/info" "$PREFIX/man" "$PREFIX/share/info" "$PREFIX/share/man" "$SYS/usr/share/man" "$SYS/usr/man"
	mkdir -p "$PREFIX/licenses"
	cp "$W/$GCC/COPYING" "$PREFIX/licenses/gcc-binutils-COPYING"
	cp "$W/$MUSL/COPYRIGHT" "$PREFIX/licenses/musl"
	cp "$W/$ZLIB/README" "$PREFIX/licenses/zlib"
	for m in X11 Xext Xrender Xau Xdmcp; do
		cp "$W/x11-libs/$m/COPYING" "$PREFIX/licenses/lib$m"
	done
	cp "$HERE/config.site" "$PREFIX/config.site"
	cp "$HERE/USAGE" "$PREFIX/README"
}
step 8-finish finish

cat > "$W/hello.c" <<'EOF'
#include <stdio.h>
#include <X11/Xlib.h>
int main(void)
{
	Display *d = XOpenDisplay(NULL);
	puts(d ? "toolchain works, X server found" : "toolchain works (no X server here)");
	return 0;
}
EOF
$T-gcc $CFLAGS -Wl,--gc-sections -s "$W/hello.c" -o "$W/hello" -lX11
"$W/hello"
echo "done: $PREFIX   (the directory $W can be removed)"
