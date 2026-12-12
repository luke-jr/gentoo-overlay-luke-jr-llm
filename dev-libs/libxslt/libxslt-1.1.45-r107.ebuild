# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# ::gentoo's dev-libs/libxslt-1.1.45-r1 (with its CVE-2026-125350 patch, under its name) plus
# the fixes Chromium carries for its bundled libxslt (third_party/libxslt/chromium/*.patch)
# that upstream libxslt and ::gentoo don't have: Chromium's ebuilds use the system's libxslt,
# and a page can run XSLT. They are files/libxslt-1.1.45-llm-NN-chromium-NNNN-*.patch
# (Chromium's numbers; its 0008 is ::gentoo's CVE patch), verbatim, NN in apply order after
# ::gentoo's patch, so they also work copied to /etc/portage/patches for ::gentoo's
# libxslt-1.1.45-r1 (which applies in name order, after the ebuild's patches). -r10x (-r100 and
# up): above ::gentoo's revisions of 1.1.45 (follow them here when there are any), below its
# next version. Drop each patch once ::gentoo's libxslt has it.

PYTHON_COMPAT=( python3_{12..14} )
inherit python-r1 multilib-minimal

DESCRIPTION="XSLT libraries and tools"
HOMEPAGE="https://gitlab.gnome.org/GNOME/libxslt"
if [[ ${PV} == 9999 ]] ; then
	EGIT_REPO_URI="https://gitlab.gnome.org/GNOME/libxslt"
	inherit autotools git-r3
else
	inherit libtool gnome.org
	KEYWORDS="~alpha amd64 arm arm64 ~hppa ~loong ~m68k ~mips ppc ppc64 ~riscv ~s390 ~sparc x86 ~arm64-macos ~x64-macos ~x64-solaris"
fi

LICENSE="MIT"
SLOT="0"
IUSE="crypt debug debugger examples python static-libs"
REQUIRED_USE="python? ( ${PYTHON_REQUIRED_USE} )"

BDEPEND=">=virtual/pkgconfig-1"
RDEPEND="
	>=dev-libs/libxml2-2.15.1:2=[${MULTILIB_USEDEP}]
	crypt? ( >=dev-libs/libgcrypt-1.5.3:=[${MULTILIB_USEDEP}] )
	python? (
		${PYTHON_DEPS}
		>=dev-libs/libxml2-2.13:2=[${MULTILIB_USEDEP},python,${PYTHON_USEDEP}]
	)
"
DEPEND="${RDEPEND}"

MULTILIB_CHOST_TOOLS=(
	/usr/bin/xslt-config
)

MULTILIB_WRAPPED_HEADERS=(
	/usr/include/libxslt/xsltconfig.h
)

PATCHES=(
	# ::gentoo's (its -r1); also applied by ::gentoo's libxslt-1.1.45-r1 itself. Chromium's
	# 0008 is the same fix.
	"${FILESDIR}"/${PN}-1.1.45-CVE-2026-125350.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-01-chromium-0004-Use-a-dedicated-node-type-to-maintain-the-list-of-ca.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-02-chromium-0005-Verify-dictionary-ownership-before-aliasing-attribut.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-03-chromium-0006-Fix-type-confusion-in-xsltParseTemplateContent.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-04-chromium-0007-Return-an-empty-node-set-from-document-function-with-invalid-uri.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-06-chromium-0009-Fix-key-pattern-parsing-and-validate-node-document-i.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-07-chromium-0010-Check-element-node-type-in-xsltLoadStylesheetPI.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-08-chromium-0011-Check-allocation-failure-in-xsltAddTextString.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-09-chromium-0012-Traverse-xslt-data-structures-better-when-normalizin.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-10-chromium-0013-Convert-CDATA-nodes-to-text-on-implicit-HTML-output.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-11-chromium-0014-Avoid-mutating-template-content-across-includes.patch
	"${FILESDIR}"/${PN}-1.1.45-llm-12-chromium-0015-Fix-pattern-extra-slot-allocation-and-error-handling.patch
)

src_prepare() {
	default

	if [[ ${PV} == 9999 ]] ; then
		eautoreconf
	else
		# Prefix always needs elibtoolize if not eautoreconf'd.
		elibtoolize
	fi
}

multilib_src_configure() {
	libxslt_configure() {
		ECONF_SOURCE="${S}" econf \
			--without-python \
			$(use_with crypt crypto) \
			$(use_with debug) \
			$(use_with debugger) \
			$(use_enable static-libs static) \
			"$@"
	}

	# Build Python bindings separately
	libxslt_configure --without-python

	if multilib_is_native_abi && use python ; then
		NATIVE_BUILD_DIR="${BUILD_DIR}"
		python_foreach_impl run_in_build_dir libxslt_configure --with-python
	fi
}

libxslt_py_emake() {
	pushd "${BUILD_DIR}"/python >/dev/null || die

	emake top_builddir="${NATIVE_BUILD_DIR}" "$@"

	popd >/dev/null || die
}

multilib_src_compile() {
	default

	if multilib_is_native_abi && use python ; then
		python_foreach_impl run_in_build_dir libxslt_py_emake all
	fi
}

multilib_src_test() {
	default

	if multilib_is_native_abi && use python ; then
		python_foreach_impl run_in_build_dir libxslt_py_emake check
	fi
}

multilib_src_install() {
	# "default" does not work here - docs are installed by multilib_src_install_all
	emake DESTDIR="${D}" install

	if multilib_is_native_abi && use python; then
		python_foreach_impl run_in_build_dir libxslt_py_emake \
			DESTDIR="${D}" \
			install

		# Hack until automake release is made for the optimise fix
		# https://git.savannah.gnu.org/cgit/automake.git/commit/?id=bde43d0481ff540418271ac37012a574a4fcf097
		python_foreach_impl python_optimize
	fi
}

multilib_src_install_all() {
	einstalldocs

	if ! use examples ; then
		rm -rf "${ED}"/usr/share/doc/${PF}/tutorial{,2} || die
		rm -rf "${ED}"/usr/share/doc/${PF}/python/examples || die
	fi

	find "${ED}" -type f -name "*.la" -delete || die
}
