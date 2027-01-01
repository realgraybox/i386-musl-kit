# Sources

Everything the toolchain is made from, except gcc and binutils, which `build.sh`
downloads into this directory.

| Directory | From |
|---|---|
| `musl-1.2.6` | the tag v1.2.6, unchanged. `git rev-parse HEAD:sources/musl-1.2.6` gives `327fcb21f2dab7b27c3c8b11f74c04fe13883526`, the tree of the [release](https://git.musl-libc.org/cgit/musl/commit/?h=v1.2.6) |
| `zlib-1.2.5` | the 1.2.5 release from github.com/madler/zlib |
| `linux-headers-2.6.25.16` | the installed headers of Linux 2.6.25.16, slightly changed so that they do not clash with musl |
| `x11-libs` | X.Org, see below |
| `xt-libs` | X.Org through OpenBSD, see the end. Only for `add-xt.sh` |

The X.Org modules are from the mirror at
[github.com/freedesktop-unofficial-mirror](https://github.com/freedesktop-unofficial-mirror).
The code is unchanged; `autoreconf` was run to make the `configure` scripts, so
that autoconf, automake and libtool are not needed for building.

| Directory | Repository | Version | Commit |
|---|---|---|---|
| `xproto` | xorg__proto__x11proto | xproto-7.0.9 | `528e313fd1f1` |
| `xextproto` | xorg__proto__xextproto | XORG-6_99_99_904-3-g88c2440 | `88c24404b44d` |
| `kbproto` | xorg__proto__kbproto | kbproto-1.0.3 | `c4f5dac457e1` |
| `inputproto` | xorg__proto__inputproto | inputproto-1.4 | `a0be30da79e3` |
| `bigfont` | xorg__proto__xf86bigfontproto | XORG-6_99_99_904-1-gd1b1b73 | `d1b1b7356e07` |
| `bigreqs` | xorg__proto__bigreqsproto | bigreqsproto-1.0.2-1-gf48a0bf | `f48a0bfa3378` |
| `xcmisc` | xorg__proto__xcmiscproto | xcmiscproto-1.1.2-1-ge4ab660 | `e4ab6602688b` |
| `xtrans` | xorg__lib__libxtrans | xtrans-1.0.2 | `5ffb704b1df9` |
| `renderproto` | xorg__proto__renderproto | renderproto-0.9.2 | `91f4e05915f5` |
| `Xau` | xorg__lib__libXau | libXau-1.0.2 | `90e34a4aa471` |
| `Xdmcp` | xorg__lib__libXdmcp | libXdmcp-1.0.2 | `f876004608f8` |
| `X11` | xorg__lib__libX11 | libX11-1_0_3 | `99c711707ad0` |
| `Xext` | xorg__lib__libXext | libXext-1.0.2-5-g5243b3f | `5243b3f7d462` |
| `Xrender` | xorg__lib__libXrender | libXrender-0.9.2 | `9fc870a4b68c` |

## xt-libs

From [github.com/openbsd/xenocara](https://github.com/openbsd/xenocara), `lib/` at commit
`b8aa64a9e455c330ca7089598eef7c932dc670d2` (31 December 2026): X.Org's releases with
OpenBSD's own changes. The manuals, specifications, tests and change logs are left out;
the code is unchanged.

| Directory | Version |
|---|---|
| `ICE` | 1.1.2 |
| `SM` | 1.2.6 |
| `Xt` | 1.3.1 |
| `Xmu` | 1.3.1 |
| `Xpm` | 3.5.20 |
| `Xaw` | 1.0.16 |
