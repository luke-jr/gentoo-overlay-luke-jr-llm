# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# ::gentoo's dev-libs/libxml2-2.15.4 plus fixes Chromium carries for its bundled libxml
# (third_party/libxml/chromium/*.patch; files/libxml2-2.15.4-chromium-*.patch here), which
# upstream libxml2 and ::gentoo don't have: Chromium's ebuilds use the system's libxml2. Not
# carried: Chromium's struct changes to tree.h (xml-attr-extra, widen-extra-field: public
# ABI), remove-getentropy (its own build), and what 2.15.4 already has. -r100 and up: above
# ::gentoo's revisions of 2.15.4 (follow them here when there are any), below its next
# version. Drop each patch once ::gentoo's libxml2 has it. html-uri-angle-brackets-test-results
# updates the test suite's expected output for escape-angle-brackets-in-html-uri (Chromium
# deletes libxml's tests); it goes with that patch.
#
# Also (-r102, -r103): fixes for libxml2 bugs upstream hasn't fixed as of 2026-12-01: the
# xmlreader and xmlBufferAddHead ones of CVE-2026-137067 to -137069 and -137072 to -137075,
# and the other open reports of the same reporter (reader reuse with XSD/RelaxNG validation,
# Schematron, XSD streaming, xmlCtxtReset, xmlwriter, xmlsave; GNOME/libxml2 issues 1163,
# 1164, 1175, 1176, 1208 to 1213 and 1215 to 1222). files/libxml2-2.15.4-sec-NN-*.patch, NN
# in apply order (so they also work copied to /etc/portage/patches, which applies in name
# order); each says what it fixes. They don't change what Chromium does: it uses no reader,
# schema, Schematron or writer; the xmlCtxtReset (sec-11, sec-13), error-path (sec-17) and
# XHTML-save (sec-22) changes run in code it uses, but on fresh parser contexts with SAX
# handlers and a new save context per node, where they change nothing. They protect the
# system's other libxml2 users. Drop each once upstream releases a fix.

PYTHON_COMPAT=( python3_{12..14} )
PYTHON_REQ_USE="xml(+)"
inherit python-r1 meson-multilib

DESCRIPTION="XML C parser and toolkit"
HOMEPAGE="https://gitlab.gnome.org/GNOME/libxml2/-/wikis/home"
if [[ ${PV} == 9999 ]] ; then
	EGIT_REPO_URI="https://gitlab.gnome.org/GNOME/libxml2"
	inherit git-r3
else
	inherit gnome.org
	KEYWORDS="~alpha amd64 arm arm64 ~hppa ~loong ~m68k ~mips ppc ppc64 ~riscv ~s390 ~sparc x86 ~arm64-macos ~x64-macos ~x64-solaris"
fi

S="${WORKDIR}/${PN}-${PV%_rc*}"

LICENSE="MIT"
# see so_version = v_maj + v_min_compat for subslot
SLOT="2/16"
IUSE="doc icu python readline static-libs test"
RESTRICT="!test? ( test )"
REQUIRED_USE="python? ( ${PYTHON_REQUIRED_USE} )"

RDEPEND="
	virtual/libiconv
	>=virtual/zlib-1.2.8-r1:=[${MULTILIB_USEDEP}]
	icu? ( >=dev-libs/icu-51.2-r1:=[${MULTILIB_USEDEP}] )
	python? ( ${PYTHON_DEPS} )
	readline? ( sys-libs/readline:= )
"
DEPEND="${RDEPEND}"
BDEPEND="
	virtual/pkgconfig
	doc? (
		app-text/docbook-xsl-stylesheets
		app-text/doxygen
		dev-libs/libxslt
	)
	python? ( app-text/doxygen )
"

MULTILIB_CHOST_TOOLS=(
	/usr/bin/xml2-config
)

PATCHES=(
	"${FILESDIR}"/${PN}-2.14.2-no-git.patch
	"${FILESDIR}"/${PN}-2.15.4-chromium-check-xmlGrowCapacity-result.patch
	"${FILESDIR}"/${PN}-2.15.4-chromium-parser-check-eof-trailing-whitespace.patch
	"${FILESDIR}"/${PN}-2.15.4-chromium-escape-angle-brackets-in-html-uri.patch
	"${FILESDIR}"/${PN}-2.15.4-chromium-html-serializer-rawtext-parent.patch
	"${FILESDIR}"/${PN}-2.15.4-html-uri-angle-brackets-test-results.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-01-buffer-addhead-nul.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-02-reader-walker-input-double-free.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-03-reader-encoding-null-input.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-04-reader-free-doc-state.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-05-reader-handed-doc-valid-states.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-06-reader-reset-state.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-07-reader-keep-current-doc.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-08-reader-reuse-schema-validation.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-09-relaxng-push-new-document.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-10-reader-walker-error-relay.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-11-parser-reset-dtd-validated.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-12-html-node-info-null.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-13-parser-reset-state.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-14-reader-fd-input-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-15-schematron-let-variables.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-16-schemas-validate-doc-no-root.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-17-parser-err-null-sax.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-18-relaxng-push-element-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-19-xmlwriter-start-document-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-20-schemas-push-attribute-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-21-schemas-valid-options-shift.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-22-save-xhtml-restore-options.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-23-reader-setschema-no-ctxt.patch
	"${FILESDIR}"/${PN}-2.15.4-sec-24-schemas-sax-after-internal-error.patch
)

src_unpack() {
	if [[ ${PV} == 9999 ]] ; then
		git-r3_src_unpack
	else
		default
	fi

	cd "${S}" || die
}

src_prepare() {
	default

	sed -e "/^dir_doc/ s/meson.project_name()$/\'${PF}\'/" -i meson.build || die
}

python_configure() {
	local emesonargs=(
		$(meson_feature icu)
		$(meson_native_use_feature readline)
		$(meson_native_use_feature readline history)
		-Ddocs=disabled
		-Dpython=enabled
		-Dschematron=enabled
	)
	mkdir "${BUILD_DIR}" || die
	pushd "${BUILD_DIR}" >/dev/null || die
	meson_src_configure
	popd >/dev/null || die
}

multilib_src_configure() {
	local emesonargs=(
		-Ddefault_library=$(multilib_native_usex static-libs both shared)
		$(meson_feature icu)
		$(meson_native_use_feature doc docs)
		$(meson_native_use_feature readline)
		$(meson_native_use_feature readline history)
		-Dpython=disabled
		-Dschematron=enabled

		# There has been a clean break with a soname bump.
		# It's time to deal with the breakage.
		# bug #935452
		-Dlegacy=disabled
	)
	meson_src_configure

	if multilib_is_native_abi && use python ; then
		python_foreach_impl python_configure
	fi
}

python_compile() {
	pushd "${BUILD_DIR}" >/dev/null || die
	meson_src_compile
	popd >/dev/null || die
}

multilib_src_compile() {
	meson_src_compile

	if multilib_is_native_abi && use python ; then
		python_foreach_impl python_compile
	fi
}

multilib_src_test() {
	meson_src_test

	if multilib_is_native_abi && use python ; then
		python_foreach_impl meson_src_test
	fi
}

python_install() {
	pushd "${BUILD_DIR}" >/dev/null || die
	meson_src_install
	python_optimize
	popd >/dev/null || die
}

multilib_src_install() {
	if multilib_is_native_abi && use python ; then
		python_foreach_impl python_install
	fi

	meson_src_install
}

pkg_postinst() {
	# We don't want to do the xmlcatalog during stage1, as xmlcatalog will not
	# be in / and stage1 builds to ROOT=/tmp/stage1root. This fixes bug #208887.
	if [[ -n "${ROOT}" ]]; then
		elog "Skipping XML catalog creation for stage building (bug #208887)."
	else
		# Need an XML catalog, so no-one writes to a non-existent one
		CATALOG="${EROOT}/etc/xml/catalog"

		# We don't want to clobber an existing catalog though,
		# only ensure that one is there
		# <obz@gentoo.org>
		if [[ ! -e "${CATALOG}" ]]; then
			[[ -d "${EROOT}/etc/xml" ]] || mkdir -p "${EROOT}/etc/xml"
			"${EPREFIX}"/usr/bin/xmlcatalog --create > "${CATALOG}"
			einfo "Created XML catalog in ${CATALOG}"
		fi
	fi
}
