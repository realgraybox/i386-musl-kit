#!/bin/sh
# add-xt.sh [PREFIX] - adds the X toolkit to a toolchain made by build.sh:
# libXt, libXmu, libXaw (the Athena widgets), libXpm, and libSM and libICE
#
# PREFIX is the toolchain (default: ./i386-musl).
#
# SESSION=yes  the real libSM and libICE.  Without it they are a small stand-in that
#              is enough for Xt: programs are 57 kb smaller, and do not talk to
#              the session manager of a desktop.
# JOBS=...     make -j
#
# Needs: make, pkg-config and a C compiler for this computer (HOSTCC, default gcc).
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX=${1:-$HERE/i386-musl}
HOSTCC=${HOSTCC:-gcc}
JOBS=${JOBS:-2}
T=i386-musl-linux-gnu
SRC=$HERE/sources/xt-libs
W=$HERE/work-xt

die() { echo "add-xt.sh: $*" >&2; exit 1; }
[ -x "$PREFIX/bin/$T-gcc" ] || die "no toolchain in $PREFIX - run build.sh first"
PREFIX=$(cd "$PREFIX" && pwd)
SYS=$PREFIX/$T/sysroot
[ -e "$SYS/usr/lib/libXt.a" ] && die "$PREFIX has libXt already"
[ -e "$W" ] && die "$W exists from an earlier build - remove it first"
for p in make patch pkg-config $HOSTCC; do
	command -v $p > /dev/null 2>&1 || die "$p is missing"
done
case $($HOSTCC -dumpmachine) in
	x86_64*) H=x86_64-pc-linux-gnu;;
	*) H=i486-pc-linux-gnu;;
esac

mkdir -p "$W/log"
LOG=$W/log
export PATH="$PREFIX/bin:$PATH"
unset CPPFLAGS LDFLAGS C_INCLUDE_PATH CPATH LIBRARY_PATH \
	PKG_CONFIG PKG_CONFIG_PATH
export CFLAGS="-Os -fomit-frame-pointer -ffunction-sections -fdata-sections"
export CC=$T-gcc AR=$T-ar RANLIB=$T-ranlib CC_FOR_BUILD=$HOSTCC
export CONFIG_SITE="$PREFIX/config.site"
export PKG_CONFIG_SYSROOT_DIR="$SYS"
export PKG_CONFIG_LIBDIR="$SYS/usr/lib/pkgconfig:$SYS/usr/share/pkgconfig"
# it asks for a newer xproto, but only for what the patch below adds
export ICE_CFLAGS=" " ICE_LIBS=" "

# run a step, with its output in a log file
step() {	# name command...
	n=$1; shift
	echo "$n"
	set +e
	( set -e; "$@" ) > "$LOG/$n.log" 2>&1
	r=$?
	set -e
	[ $r = 0 ] || { tail -n 20 "$LOG/$n.log"; die "$n failed, see $LOG/$n.log"; }
}

unpack() {
	cp -R "$SRC" "$W/src"
	cd "$W/src"
	# see build.sh: keep make from running autoconf and automake
	find . -type f -exec touch -t 202601010000 {} +
	find . -name aclocal.m4 -exec touch -t 202601010001 {} +
	find . \( -name configure -o -name Makefile.in -o -name '*.h.in' \) \
		-exec touch -t 202601010002 {} +
	patch -p1 < "$HERE/patches/xt/110-no-fontset-message.patch"
	# the header may have it from an earlier run
	grep -q _X_NORETURN "$SYS/usr/include/X11/Xfuncproto.h" ||
		patch -d "$SYS/usr/include/X11" -p1 < "$HERE/patches/xt/100-xfuncproto.patch"
}

config() {	# directory [configure options]
	cd "$W/src/$1"; shift
	./configure --prefix=/usr --build=$H --host=$T --disable-shared --enable-static \
		--enable-malloc0returnsnull=no "$@"
}

lib() {		# directory subdirectories [configure options]
	d=$1; s=$2; shift 2
	config $d "$@"
	for i in $s; do make -j$JOBS -C $i; done
	for i in $s; do make -C $i DESTDIR="$SYS" install; done
	make DESTDIR="$SYS" install-pkgconfigDATA
	# libtool files hold build paths and are not needed for static libraries
	rm -f "$SYS"/usr/lib/*.la
	rm -rf "$SYS/usr/share/man"
	cp COPYING "$PREFIX/licenses/lib$d"
}

headers() {	# directory [configure options]: only what programs include
	d=$1
	config "$@"
	make -C src DESTDIR="$SYS" install-data
	make DESTDIR="$SYS" install-pkgconfigDATA
	cp COPYING "$PREFIX/licenses/lib$d"
}

nosession() {
	headers SM --without-libuuid --disable-ipv6
	cd "$W"
	$CC $CFLAGS -c "$HERE/patches/xt/nosession.c" -o nosession.o
	$AR rc "$SYS/usr/lib/libSM.a" nosession.o
	$RANLIB "$SYS/usr/lib/libSM.a"
	$AR rc "$SYS/usr/lib/libICE.a"		# empty, for makefiles that name it
}

step 1-unpack unpack
if [ "$SESSION" = yes ]; then
	step 2-ICE lib ICE src --disable-ipv6
	step 3-SM lib SM src --without-libuuid --disable-ipv6
else
	step 2-ICE headers ICE --disable-ipv6
	step 3-SM nosession
fi
# AltGr and layouts are handled by libX11
step 4-Xt lib Xt "util src include" --disable-xkb
step 5-Xmu lib Xmu "include src"
step 6-Xpm lib Xpm "include src" --disable-open-zfile
athena() {
	lib Xaw "include src" --disable-xaw6
	rm -f "$SYS"/usr/lib/libXaw*.so*
	ln -sf libXaw7.a "$SYS/usr/lib/libXaw.a"
}
step 7-Xaw athena

cat > "$W/hello.c" <<'EOF'
#include <stdio.h>
#include <X11/Intrinsic.h>
#include <X11/StringDefs.h>
#include <X11/Shell.h>
#include <X11/Xaw/Command.h>
int main(int argc, char **argv)
{
	XtAppContext app;
	Display *d;

	XtToolkitInitialize();
	app = XtCreateApplicationContext();
	d = XtOpenDisplay(app, NULL, "hello", "Hello", NULL, 0, &argc, argv);
	if (d) {
		Widget top = XtAppCreateShell("hello", "Hello",
			applicationShellWidgetClass, d, NULL, 0);
		XtCreateManagedWidget("Hello", commandWidgetClass, top, NULL, 0);
		XtRealizeWidget(top);
		XSync(d, False);
	}
	puts(d ? "the toolkit works" : "the toolkit works (no X server here)");
	return 0;
}
EOF
$CC $CFLAGS -Wl,--gc-sections -s "$W/hello.c" -o "$W/hello" \
	-lXaw -lXmu -lXt -lSM -lICE -lXpm -lXext -lX11
"$W/hello"
echo "done: libXt, libXmu, libXaw, libXpm in $PREFIX   ($W can be removed)"
