# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# ::gentoo's dev-libs/libxml2-2.15.4 plus fixes upstream libxml2 and ::gentoo don't have, as
# files/libxml2-2.15.4-llm-NN-*.patch, NN in apply order (so they also work copied to
# /etc/portage/patches, which applies in name order; they apply to plain 2.15.4). -r100 and up:
# above ::gentoo's revisions of 2.15.4 (follow them here when there are any), below its next
# version. Drop each patch once ::gentoo's libxml2 has it.
#
# llm-NN-chromium-*: fixes Chromium carries for its bundled libxml
# (third_party/libxml/chromium/*.patch, verbatim): Chromium's ebuilds use the system's libxml2.
# Not carried: Chromium's struct changes to tree.h (xml-attr-extra, widen-extra-field: public
# ABI), remove-getentropy (its own build), and what 2.15.4 already has. llm-05 updates the test
# suite's expected output for llm-03 (Chromium deletes libxml's tests); it goes with that
# patch.
#
# llm-NN-sec-* (-r102, -r103): fixes for libxml2 bugs upstream hasn't fixed as of 2026-12-01:
# the xmlreader and xmlBufferAddHead ones of CVE-2026-137067 to -137069 and -137072 to -137075,
# and the other open reports of the same reporter (reader reuse with XSD/RelaxNG validation,
# Schematron, XSD streaming, xmlCtxtReset, xmlwriter, xmlsave; GNOME/libxml2 issues 1163, 1164,
# 1175, 1176, 1208 to 1213 and 1215 to 1222); each says what it fixes. They don't change what
# Chromium does. It uses no schema, RelaxNG or Schematron validation. Its reader and writer
# (third_party/libxml/chromium's XmlReader and XmlWriter) make a new reader or writer per
# document, without validation, and never read from a file descriptor or ask the reader for its
# encoding, document or remainder, so the reader-reuse, walker, validation, fd, encoding and
# writer-reuse fixes don't apply. Nothing in Chromium or libxslt calls xmlBufferAddHead
# (llm-06) or sets record_info (llm-17). The xmlCtxtReset (llm-16, llm-18), error-path (llm-22)
# and XHTML-save (llm-27) changes run in code it uses, but on fresh parser contexts with SAX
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
	"${FILESDIR}"/${PN}-2.15.4-llm-01-chromium-check-xmlGrowCapacity-result.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-02-chromium-parser-check-eof-trailing-whitespace.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-03-chromium-escape-angle-brackets-in-html-uri.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-04-chromium-html-serializer-rawtext-parent.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-05-escape-angle-brackets-in-html-uri-test-results.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-06-sec-buffer-addhead-nul.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-07-sec-reader-walker-input-double-free.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-08-sec-reader-encoding-null-input.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-09-sec-reader-free-doc-state.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-10-sec-reader-handed-doc-valid-states.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-11-sec-reader-reset-state.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-12-sec-reader-keep-current-doc.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-13-sec-reader-reuse-schema-validation.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-14-sec-relaxng-push-new-document.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-15-sec-reader-walker-error-relay.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-16-sec-parser-reset-dtd-validated.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-17-sec-html-node-info-null.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-18-sec-parser-reset-state.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-19-sec-reader-fd-input-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-20-sec-schematron-let-variables.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-21-sec-schemas-validate-doc-no-root.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-22-sec-parser-err-null-sax.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-23-sec-relaxng-push-element-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-24-sec-xmlwriter-start-document-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-25-sec-schemas-push-attribute-leak.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-26-sec-schemas-valid-options-shift.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-27-sec-save-xhtml-restore-options.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-28-sec-reader-setschema-no-ctxt.patch
	"${FILESDIR}"/${PN}-2.15.4-llm-29-sec-schemas-sax-after-internal-error.patch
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
