# Copyright 2009-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

# @ECLASS: chromium-llm.eclass
# @SUPPORTED_EAPIS: 8
# @BLURB: www-client/chromium, built entirely from source
# @DESCRIPTION:
# The build of www-client/chromium (doc/chromium.md), shared by its ebuilds. An ebuild sets,
# before inheriting this eclass, upstream's pins for its version (the variables its global
# scope uses: toolchain and tool versions, the commits of the generators' inputs, ...; see an
# ebuild), and LLVM_COMPAT and RUST_MIN_VER. After inheriting it, it sets DESCRIPTION,
# HOMEPAGE, LICENSE, SLOT and KEYWORDS, the patch lists below, and defines
# chromium_crubit_rustfmt (unless CHROMIUM_UPSTREAM_CRUBIT is set).
#
# Changing this eclass: every ebuild in the tree uses it, the older versions too. A change
# made for a new version must not change what the existing ebuilds do: make it opt-in (a
# variable, array or function the existing ebuilds don't set, whose default is the old
# behaviour), or put it in the new ebuild. scripts/chromium-ebuild-env/ checks this: it
# compares every ebuild's metadata, functions and variables before and after a change.

# @ECLASS_VARIABLE: CHROMIUM_TARBALL_PV
# @DEFAULT_UNSET
# @DESCRIPTION:
# The version of the source tarball, when it isn't the tag's (${PV%%_*}). Versions:
#   <tag>            Google's release, from its tarball
#   <tag>_pre        Google's release (or a tag) that has no tarball yet
#   <tag>_p<N>       the bleeding edge: the tag's tarball, plus the branch's changes up to
#                    refs/branch-heads/<build>@{#N} and other carried fixes (CHROMIUM_FIXES)
#   <tag>_p<N>_pre   the same without the tag's tarball
# Each _pre is built from an older tarball plus
# files/chromium-${CHROMIUM_TARBALL_PV}-to-<tag>.patch (scripts/chromium-delta).
# Defaults to the tag.

# @ECLASS_VARIABLE: CHROMIUM_TARBALL_SOURCE
# @DEFAULT_UNSET
# @DESCRIPTION:
# Where the source tarball comes from, set before inherit. Unset (all older ebuilds): Google's
# official "lite" tarball, chromium-${CHROMIUM_TARBALL_PV}-lite.tar.xz. "linux-tarballs": the
# chromium-linux-tarballs project's chromium-${CHROMIUM_TARBALL_PV}-linux.tar.xz (the release
# ::gentoo uses, on GitHub), for a version Google has no lite tarball of. Its top directory is
# chromium-${CHROMIUM_TARBALL_PV}/, like the lite one's.

# @ECLASS_VARIABLE: CHROMIUM_FIXES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Patches in files/ applied first, with git apply (after the upgrade patch): fixes, usually
# security fixes, that upstream hasn't merged to this version's branch yet.

# @ECLASS_VARIABLE: CHROMIUM_PATCHES
# @DEFAULT_UNSET
# @DESCRIPTION:
# The overlay's patches in files/, applied after the Gentoo patchset's common ones.

# @ECLASS_VARIABLE: CHROMIUM_COPIUM_PATCHES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Copium's patches (COPIUM_COMMIT), applied with the system toolchain.

# @ECLASS_VARIABLE: CHROMIUM_TOOLCHAIN_PATCHES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Patches in files/ applied with the system toolchain, after the Gentoo patchset's other
# categories (the system Crubit's).

# @ECLASS_VARIABLE: CHROMIUM_HARDENED_PATCHES
# @DEFAULT_UNSET
# @DESCRIPTION:
# Patches in files/ applied with USE=hardened.

# @ECLASS_VARIABLE: CHROMIUM_KEEPLIBS
# @DEFAULT_UNSET
# @DESCRIPTION:
# Bundled sources the unbundling keeps besides the eclass's list (new ones the build uses).

# @ECLASS_VARIABLE: CHROMIUM_KEEPLIBS_DROP
# @DEFAULT_UNSET
# @DESCRIPTION:
# Entries of the eclass's list of kept bundled sources that this version no longer has (158:
# third_party/khronos).

# @ECLASS_VARIABLE: CHROMIUM_TS_DEFINITIONS_KEPT
# @DEFAULT_UNSET
# @DESCRIPTION:
# Extension API TypeScript declarations of the eclass's regenerated ones that this version keeps
# as source (158: tools/typescript/definitions/wallpaper.d.ts, whose schema it removed).

# @ECLASS_VARIABLE: CHROMIUM_RUST_STDLIB_ADDED
# @DEFAULT_UNSET
# @DESCRIPTION:
# With the system Rust: crates of its prebuilt stdlib that Chromium's list of them
# (build/rust/std/BUILD.gn) lacks, as Chromium's list follows its own, newer Rust (158 dropped
# addr2line, adler2, gimli and miniz_oxide, which Rust 1.98's std still links). Passed as
# added_rust_stdlib_libs.

# @ECLASS_VARIABLE: CDDLCONV_VER
# @REQUIRED
# @DESCRIPTION:
# The dev-util/cddlconv slot chromium-bidi's protocol types are made with.

# @ECLASS_VARIABLE: HB_UCD_FILES
# @DEFAULT_UNSET
# @DESCRIPTION:
# HarfBuzz's Unicode data, file by file (from unicodetools), for a Unicode version whose zipped
# UCD isn't published. Unset: the zipped UCD.

# @ECLASS_VARIABLE: GN_BELOW_VER
# @DEFAULT_UNSET
# @DESCRIPTION:
# The first dev-build/gn version that rejects this Chromium's build files, for an older major
# whose BUILD.gn files predate a stricter gn check (gn is one slot, so a newer major's gn can be
# installed). Unset: no upper bound. 158 and 159: 0.2658, the first of our gn versions with gn
# c586750ed7 ("Check headers as well as sources for generated files"), which fails gn gen with
# 221 "Input to target not generated by a dependency" errors (cxx-generated headers); Chromium
# fixed its BUILD.gn files for it only in 160.

# @ECLASS_VARIABLE: CHROMIUM_UPSTREAM_CRUBIT
# @DEFAULT_UNSET
# @DESCRIPTION:
# Set (158 and later) when Chromium itself supports a system Crubit (its rust_crubit_root GN
# argument, with bindings of the prebuilt stdlib), so the ebuild has no Crubit patch: no
# chromium_crubit_rustfmt, and no rust_crubit_clang_format GN argument (the patch's; upstream
# formats Crubit's output only with its own toolchain). Unset: the ebuild's Crubit patch.

# @ECLASS_VARIABLE: CHROMIUM_RUST_API_FROM_CPP
# @PRE_INHERIT
# @DEFAULT_UNSET
# @DESCRIPTION:
# Set (161 and later) when the build uses Crubit's rust_api_from_cpp (rs_bindings_from_cc,
# Rust bindings for C++ code; 161's CBOR reader and writer need it): the dev-util/crubit
# dependency then needs USE=rust-api-from-cpp. Unset: only cc_bindings_from_rs (copium's
# patches turn rust_api_from_cpp off).

# @ECLASS_VARIABLE: CHROMIUM_PDFIUM_SRC_SUBDIR
# @DEFAULT_UNSET
# @DESCRIPTION:
# The subdirectory of pdfium's third_party/libopenjpeg and third_party/libtiff that has their
# upstream sources ("src" since 158, where pdfium's own files stay one level up). Unset: the
# sources are in those directories themselves.

# @ECLASS_VARIABLE: CHROMIUM_GNRT_SLOT
# @DEFAULT_UNSET
# @DESCRIPTION:
# The dev-util/gnrt slot (an older major's) when this version's tools/crates/gnrt is the same as
# that major's (159: 158's). Unset: the major version's own.

# @ECLASS_VARIABLE: ICU4X_DATAGEN_CLDR_VER
# @DEFAULT_UNSET
# @DESCRIPTION:
# Set (159 and later) when Chromium checks in ICU4X baked data made by its icu4x_datagen
# (third_party/rust/icu4x_data): the CLDR version of the sources it is made from, which the tags
# of its icu_provider_source name, with ICU4X_DATAGEN_ICUEXPORT_VER (ICU's export data),
# ICU4X_DATAGEN_UNICODE_VER (Unicode's character data), ICU4X_DATAGEN_TZDB_VER (the tzdb) and
# ICU4X_DATAGEN_LSTM_VER (the segmenter's LSTM models). The data is regenerated with
# dev-util/chromium-icu4x-datagen. Unset: no such data.

# @ECLASS_VARIABLE: CHROMIUM_ICU4X_DATAGEN_SLOT
# @DEFAULT_UNSET
# @DESCRIPTION:
# With ICU4X_DATAGEN_CLDR_VER: the dev-util/chromium-icu4x-datagen slot (an older major's) when
# this version's tools/crates/icu4x_datagen is the same as that major's (160: 159's). Unset: the
# major version's own.

# @ECLASS_VARIABLE: BLINK_EMOJI_UNICODE_VER
# @DEFAULT_UNSET
# @DESCRIPTION:
# Set (160 and later) when Blink checks in its emoji property table
# (third_party/blink/renderer/platform/text/character_emoji_data.h, made by
# generate_character_emoji_data.py from Unicode's emoji-data.txt): the Unicode version it names.
# The table is regenerated from that version's emoji-data.txt. Unset: no such table.

# @ECLASS_VARIABLE: CHROMIUM_BUILD_DIR
# @USER_VARIABLE
# @DEFAULT_UNSET
# @DESCRIPTION:
# Opt-in (e.g. in make.conf): keep the build tree in this directory between builds, so that the
# next build of the same major version only rebuilds what changed. It is expanded in pkg_setup,
# with MAJOR set to the major version, and the toolchain's LLVM_SLOT and RUST_SLOT (both empty
# with USE=bundled-toolchain). Portage expands variables in make.conf even single-quoted, so
# escape the $, e.g.
#   CHROMIUM_BUILD_DIR="/var/tmp/portage/chromium-build/\${MAJOR}"
#   CHROMIUM_BUILD_DIR="/var/tmp/portage/chromium-build/\${MAJOR}-llvm\${LLVM_SLOT:-bundled}"
# The sources are unpacked to its src/ (S), replacing the last build's, and the checked-in
# generated files the build regenerates are moved aside to its upstream-generated/ (the same
# filesystem as src/: a rename each); everything else is in its build/, which stays: the build directory (build/Release), and the tree's records (state,
# owner, mojom-message-id-salt, toolchains). Before each ninja run, files whose contents are
# those of the last run (whatever build it was in) get that run's timestamp back, changed ones a
# new one
# (files/chromium-build-tree.py). ninja tracks system headers too (system_headers_in_deps). A
# toolchain change (not tracked by ninja) gets a warning: delete build/ for a full build. One
# build at a time uses the directory: another one waits until it is done. USE=pgo builds
# everything twice anyway. The tree can be moved (src/ and build/ together, with their
# timestamps; then set CHROMIUM_BUILD_DIR to the new place), but GN writes paths outside it (the
# system's headers, Crubit's support library, ...) relative to build/Release: at another
# directory depth, the steps that use them are run again once.

# @ECLASS_VARIABLE: CHROMIUM_REGEN_CHECKPOINT
# @USER_VARIABLE
# @DEFAULT_UNSET
# @DESCRIPTION:
# For a test harness: a directory. When every regeneration step is done (in src_compile, before
# ninja builds chrome), the build touches its "regenerated" and waits until it can lock its
# "lock" (flock), so that a harness holding that lock can check the regenerated files (e.g.
# scripts/chromium-tests/verify-regenerated.py) before the long build, and then release it.
# Set it from the first phase on (e.g. for "ebuild ... clean prepare" too): Portage keeps it in the
# build's saved environment then, but filters the calling environment of later phases to its own
# whitelist.

# @ECLASS_VARIABLE: CHROMIUM_BUILD_DIR_KEEP_SRC
# @USER_VARIABLE
# @DEFAULT_UNSET
# @DESCRIPTION:
# With CHROMIUM_BUILD_DIR, the kept build tree's src/ is emptied at the end of src_install: the
# next build unpacks its own sources anyway, only build/ is reused. (Its upstream-generated/, the
# checked-in generated files moved aside, is always removed then.) 1 keeps them until the next
# build, 0 removes them; unset, FEATURES=keepwork keeps them.

# @FUNCTION: chromium_crubit_rustfmt
# @USAGE: <suffix>
# @DESCRIPTION:
# Defined by the ebuild, unless CHROMIUM_UPSTREAM_CRUBIT is set. Points the files its Crubit
# patch adds or changes at the selected Rust's rustfmt (rustfmt<suffix>). Called by
# src_prepare with the system toolchain.

case ${EAPI} in
	8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} not supported" ;;
esac

if [[ -z ${_CHROMIUM_LLM_ECLASS} ]]; then
_CHROMIUM_LLM_ECLASS=1

# PACKAGING NOTES

# Upstream roll their bundled Clang every two weeks, and the bundled Rust
# is rolled regularly and depends on that. While we do our best to build
# with system Clang, we may eventually hit the point where we need to use
# the bundled Clang due to the use of prerelease features.

# USE=bundled-toolchain is intended for users who want to use the same toolchain
# as the upstream releases. It's also a good fallback in case we fall behind
# and need to get a release out quickly (less likely with `dev` in-tree).
# We can't rely on it as a default since the toolchain is only shipped for x86-64;
# other architectures will need to use system toolchain.

RUST_SHORT_HASH=${BUNDLED_RUST_VER:0:10}-${BUNDLED_RUST_VER##*-}
VIRTUALX_REQUIRED="pgo"

CHROMIUM_LANGS="af am ar bg bn ca cs da de el en-GB es es-419 et fa fi fil fr gu he
	hi hr hu id it ja kn ko lt lv ml mr ms nb nl pl pt-BR pt-PT ro ru sk sl sr
	sv sw ta te th tr uk ur vi zh-CN zh-TW"
PYTHON_COMPAT=( python3_{11..14} )
PYTHON_REQ_USE="xml(+)"
RUST_NEEDS_LLVM="yes please"
RUST_OPTIONAL="yes" # Not actually optional, but we don't need system Rust (or LLVM) with USE=bundled-toolchain
RUST_REQ_USE="rustfmt" # Upstream run rustfmt on bindgen output, so we need it to be available.

# No llvm-r1 or llvm-r2 here: with RUST_NEEDS_LLVM, rust.eclass inherits the one ::gentoo's Rust
# uses (llvm-r2 since 2026-11-09, llvm-r1 before), and both can't be inherited together.
inherit check-reqs chromium-2 desktop flag-o-matic multiprocessing ninja-utils pax-utils
inherit python-any-r1 readme.gentoo-r1 rust systemd toolchain-funcs virtualx xdg-utils

: "${CHROMIUM_TARBALL_PV:=${PV%%_*}}"
# The sources are in src/ and everything built from them in build/ (WORKDIR's, or the kept build
# tree's): the build directory (gn gen, ninja) is build/Release, outside the sources, here
# relative to S.
# With a kept build tree (CHROMIUM_BUILD_DIR), S is its src/ (set in pkg_setup).
S="${WORKDIR}/src"
CHROMIUM_OUT=../build/Release
# Google's official "lite" source tarball, or the chromium-linux-tarballs one with
# CHROMIUM_TARBALL_SOURCE=linux-tarballs (as for 156, whose 156.0.8078.47 had none at
# chromium-linux-tarballs, which ::gentoo uses). For 156.0.8078.12, the two have the same content,
# apart from one empty test file (chrome/test/data/webui/i18n_process_css_test.html).
if [[ ${CHROMIUM_TARBALL_SOURCE} == linux-tarballs ]]; then
	_chromium_tarball_uri="https://github.com/chromium-linux-tarballs/chromium-tarballs/releases/download/${CHROMIUM_TARBALL_PV}/chromium-${CHROMIUM_TARBALL_PV}-linux.tar.xz"
else
	_chromium_tarball_uri="https://commondatastorage.googleapis.com/chromium-browser-official/chromium-${CHROMIUM_TARBALL_PV}-lite.tar.xz"
fi
SRC_URI="${_chromium_tarball_uri}
	https://github.com/Polymer/polymer/archive/refs/tags/v${POLYMER_VER}.tar.gz
		-> polymer-${POLYMER_VER}.gh.tar.gz
	https://github.com/webcomponents/shadycss/archive/${SHADYCSS_COMMIT}.tar.gz
		-> shadycss-${SHADYCSS_COMMIT}.gh.tar.gz
	!bundled-toolchain? (
		https://codeberg.org/selfisekai/copium/archive/${COPIUM_COMMIT}.tar.gz
			-> chromium-patches-copium-${COPIUM_COMMIT:0:10}.tar.gz
	)
	bundled-toolchain? (
		https://commondatastorage.googleapis.com/chromium-browser-clang/Linux_x64/clang-${BUNDLED_CLANG_VER}.tar.xz
			-> chromium-clang-${BUNDLED_CLANG_VER}.tar.xz
		https://commondatastorage.googleapis.com/chromium-browser-clang/Linux_x64/rust-toolchain-${BUNDLED_RUST_VER}-${BUNDLED_CLANG_VER%-*}.tar.xz
			-> chromium-rust-toolchain-${RUST_SHORT_HASH}-${BUNDLED_CLANG_VER%-*}.tar.xz
	)
	test? (
		https://chromium-fonts.storage.googleapis.com/${TEST_FONT} -> chromium-testfonts-${TEST_FONT:0:10}.tar.gz
	)
	ppc64? (
		https://gitlab.raptorengineering.com/raptor-engineering-public/chromium/openpower-patches/-/archive/${PPC64_HASH}/openpower-patches-${PPC64_HASH}.tar.bz2 -> chromium-openpower-${PPC64_HASH:0:10}.tar.bz2
	)
	pgo? ( https://github.com/elkablo/chromium-profiler/releases/download/v0.2/chromium-profiler-0.2.tar )"
unset _chromium_tarball_uri

# The inputs of the regenerated files; the ebuild's pins say what each is.
SRC_URI+="
	https://raw.githubusercontent.com/KhronosGroup/OpenGL-Registry/${ANGLE_GL_REGISTRY_COMMIT}/xml/gl.xml
		-> OpenGL-Registry-${ANGLE_GL_REGISTRY_COMMIT:0:8}-gl.xml
	https://raw.githubusercontent.com/KhronosGroup/OpenGL-Registry/${ANGLE_GL_REGISTRY_COMMIT}/xml/glx.xml
		-> OpenGL-Registry-${ANGLE_GL_REGISTRY_COMMIT:0:8}-glx.xml
	https://raw.githubusercontent.com/KhronosGroup/OpenGL-Registry/${ANGLE_GL_REGISTRY_COMMIT}/xml/wgl.xml
		-> OpenGL-Registry-${ANGLE_GL_REGISTRY_COMMIT:0:8}-wgl.xml
	https://raw.githubusercontent.com/KhronosGroup/EGL-Registry/${ANGLE_EGL_REGISTRY_COMMIT}/api/egl.xml
		-> EGL-Registry-${ANGLE_EGL_REGISTRY_COMMIT:0:8}-egl.xml
	https://raw.githubusercontent.com/KhronosGroup/OpenCL-Docs/${ANGLE_CL_DOCS_COMMIT}/xml/cl.xml
		-> OpenCL-Docs-${ANGLE_CL_DOCS_COMMIT:0:8}-cl.xml
	https://raw.githubusercontent.com/KhronosGroup/Vulkan-Headers/${VULKAN_HEADERS_COMMIT}/registry/vk.xml
		-> Vulkan-Headers-${VULKAN_HEADERS_COMMIT:0:8}-vk.xml
	https://files.pythonhosted.org/packages/source/p/perfect-hash/perfect-hash-${ANGLE_PERFECT_HASH_VER}.tar.gz
"

UNICODETOOLS_DATA="https://raw.githubusercontent.com/unicode-org/unicodetools/${UNICODETOOLS_COMMIT}/unicodetools/data"

SRC_URI+="
	https://unicode.org/Public/zipped/${ICU_UNICODE_VER}/UCD.zip -> unicode-data-${ICU_UNICODE_VER}-UCD.zip
	${UNICODETOOLS_DATA}/idna/${ICU_UNICODE_VER}/IdnaMappingTable.txt
		-> unicode-${ICU_UNICODE_VER}-IdnaMappingTable.txt
	https://unicode.org/Public/${ICU_UNICODE_VER}/security/uts39-data-${ICU_UNICODE_VER}.zip
	${UNICODETOOLS_DATA}/emoji/${ICU_UNICODE_VER%.0}/emoji-sequences.txt
		-> unicode-emoji-sequences-${ICU_UNICODE_VER}.txt
	${UNICODETOOLS_DATA}/emoji/${ICU_UNICODE_VER%.0}/emoji-zwj-sequences.txt
		-> unicode-emoji-zwj-sequences-${ICU_UNICODE_VER}.txt
"
for _f in ${ICU_TOOLS_FILES}; do
	SRC_URI+=" https://raw.githubusercontent.com/unicode-org/icu/${ICU_TOOLS_COMMIT}/tools/unicode/${_f}
		-> icu-${ICU_TOOLS_COMMIT:0:10}-${_f//\//-}"
done
unset _f

for _m in ${DAWN_GO_MODULES}; do
	for _e in mod zip; do
		SRC_URI+=" https://proxy.golang.org/${_m%@*}/@v/${_m#*@}.${_e} -> gomod-${_m//\//-}.${_e}"
	done
done
unset _m _e

for _f in genvk.py reflib.py extdependency.py; do
	SRC_URI+=" https://raw.githubusercontent.com/KhronosGroup/Vulkan-Docs/${VULKAN_DOCS_COMMIT}/scripts/${_f}
		-> vulkan-docs-${VULKAN_DOCS_COMMIT:0:10}-${_f}"
done
unset _f

SRC_URI+="
	amd64? (
		https://github.com/llvm-mirror/llvm/archive/${SWS_LLVM_COMMIT}.tar.gz
			-> llvm-mirror-${SWS_LLVM_COMMIT}.gh.tar.gz
	)
	https://github.com/KhronosGroup/Vulkan-Headers/archive/${SWS_VULKAN_HEADERS_COMMIT}.tar.gz
		-> Vulkan-Headers-${SWS_VULKAN_HEADERS_COMMIT}.gh.tar.gz
	https://github.com/KhronosGroup/Vulkan-Headers/archive/${SWS_VIDEO_HEADERS_COMMIT}.tar.gz
		-> Vulkan-Headers-${SWS_VIDEO_HEADERS_COMMIT}.gh.tar.gz
	https://github.com/KhronosGroup/Vulkan-Hpp/archive/${SWS_VULKAN_HPP_COMMIT}.tar.gz
		-> Vulkan-Hpp-${SWS_VULKAN_HPP_COMMIT}.gh.tar.gz
	https://github.com/leethomason/tinyxml2/archive/${SWS_TINYXML2_COMMIT}.tar.gz
		-> tinyxml2-${SWS_TINYXML2_COMMIT}.gh.tar.gz
"
for _c in ${SWS_VULKAN_DOCS_COMMIT} ${SWS_VIDEO_DOCS_COMMIT}; do
	for _f in genvk.py reflib.py extdependency.py; do
		SRC_URI+=" https://raw.githubusercontent.com/KhronosGroup/Vulkan-Docs/${_c}/scripts/${_f}
			-> vulkan-docs-${_c:0:10}-${_f}"
	done
done
unset _c _f

for _k in ${KHRONOS_HEADERS}; do
	_p=( ${_k//:/ } ) # repository commit directory registry destination headers
	for _f in genheaders.py reg.py "${_p[3]}"; do
		SRC_URI+=" https://raw.githubusercontent.com/KhronosGroup/${_p[0]}/${_p[1]}/${_p[2]}/${_f}
			-> ${_p[0]}-${_p[1]:0:10}-${_f}"
	done
done
unset _k _p _f

SRC_URI+="
	openxr? (
		https://github.com/KhronosGroup/OpenXR-SDK-Source/archive/refs/tags/release-${OPENXR_VER}.tar.gz
			-> OpenXR-SDK-Source-${OPENXR_VER}.tar.gz
	)
"

SRC_URI+="
	https://raw.githubusercontent.com/uclouvain/openjpeg/${PDFIUM_OPENJPEG_COMMIT}/src/lib/openjp2/t1_ht_generate_luts.c
		-> openjpeg-${PDFIUM_OPENJPEG_COMMIT:0:10}-t1_ht_generate_luts.c
	https://gitlab.com/libtiff/libtiff/-/raw/${PDFIUM_LIBTIFF_COMMIT}/tools/mkg3states.c
		-> libtiff-${PDFIUM_LIBTIFF_COMMIT:0:10}-mkg3states.c"

for _s in ${CHROMIUM_BIDI_SPECS}; do
	_p=( ${_s//:/ } ) # repository commit files
	for _f in ${_p[2]//,/ }; do
		SRC_URI+=" https://raw.githubusercontent.com/${_p[0]}/${_p[1]}/${_f}
			-> chromium-bidi-${_p[0]#*/}-${_p[1]:0:10}-${_f//\//-}"
	done
done
unset _s _p _f

for _m in ${SKIA_GO_MODULES}; do
	for _e in mod zip; do
		SRC_URI+=" https://proxy.golang.org/${_m%@*}/@v/${_m#*@}.${_e} -> gomod-${_m//\//-}.${_e}"
	done
done
unset _m _e

SRC_URI+=" https://github.com/google/wuffs/archive/${WUFFS_COMMIT}.tar.gz -> wuffs-${WUFFS_COMMIT}.gh.tar.gz"

SRC_URI+=" https://github.com/simdutf/simdutf/archive/${SIMDUTF_COMMIT}.tar.gz -> simdutf-${SIMDUTF_COMMIT}.gh.tar.gz"

for _f in CaseFolding Scripts UnicodeData; do
	SRC_URI+=" ${UNICODETOOLS_DATA}/ucd/${RE2_UNICODE_VER}/${_f}.txt -> unicode-${RE2_UNICODE_VER}-${_f}.txt"
done
unset _f

SRC_URI+=" https://raw.githubusercontent.com/pallets/jinja/${JINJA_COMMIT}/scripts/generate_identifier_pattern.py
	-> jinja-${JINJA_COMMIT:0:10}-generate_identifier_pattern.py"

SRC_URI+="
	!system-harfbuzz? ("
# Unicode's zipped UCD, or (HB_UCD_FILES) the UCD files they read, one by one, when it isn't published.
[[ -z ${HB_UCD_FILES} ]] &&
	SRC_URI+=" https://unicode.org/Public/zipped/${HB_UNICODE_VER}/UCD.zip -> unicode-data-${HB_UNICODE_VER}-UCD.zip"
SRC_URI+="
		https://www.unicode.org/Public/${HB_UNICODE_VER}/ucdxml/ucd.nounihan.grouped.zip
			-> unicode-${HB_UNICODE_VER}-ucd.nounihan.grouped.zip
		${UNICODETOOLS_DATA}/emoji/${HB_UNICODE_VER%.0}/emoji-test.txt
			-> unicode-emoji-test-${HB_UNICODE_VER}.txt
		https://files.pythonhosted.org/packages/source/p/packtab/packtab-${HB_PACKTAB_VER}.tar.gz
"
for _f in ${HB_UCD_FILES}; do
	SRC_URI+=" ${UNICODETOOLS_DATA}/ucd/${HB_UNICODE_VER}/${_f}.txt -> unicode-${HB_UNICODE_VER}-${_f##*/}.txt"
done
unset _f
SRC_URI+=" )"

# Blink's emoji property table (BLINK_EMOJI_UNICODE_VER, see chromium_regen_blink_emoji); the same
# file as HarfBuzz's emoji/emoji-data with HB_UCD_FILES.
[[ -n ${BLINK_EMOJI_UNICODE_VER} ]] && SRC_URI+="
	${UNICODETOOLS_DATA}/ucd/${BLINK_EMOJI_UNICODE_VER}/emoji/emoji-data.txt
		-> unicode-${BLINK_EMOJI_UNICODE_VER}-emoji-data.txt
"

SRC_URI+=" !prebuilt-chromedriver-atoms? (
	https://github.com/SeleniumHQ/selenium/archive/${SELENIUM_COMMIT}.tar.gz -> selenium-${SELENIUM_COMMIT}.gh.tar.gz
)"

# The sources of ICU4X's baked data (ICU4X_DATAGEN_CLDR_VER, see chromium_regen_icu4x_data).
[[ -n ${ICU4X_DATAGEN_CLDR_VER} ]] && SRC_URI+="
	https://github.com/unicode-org/cldr-json/releases/download/${ICU4X_DATAGEN_CLDR_VER}/cldr-${ICU4X_DATAGEN_CLDR_VER}-json-full.zip
	https://github.com/unicode-org/icu/releases/download/release-${ICU4X_DATAGEN_ICUEXPORT_VER}/icu4x-icuexportdata-${ICU4X_DATAGEN_ICUEXPORT_VER}.zip
	https://www.unicode.org/Public/${ICU4X_DATAGEN_UNICODE_VER}/ucd/UCD.zip -> unicode-data-${ICU4X_DATAGEN_UNICODE_VER}-UCD.zip
	https://www.unicode.org/Public/${ICU4X_DATAGEN_UNICODE_VER}/emoji/emoji-sequences.txt
		-> unicode-${ICU4X_DATAGEN_UNICODE_VER}-emoji-sequences.txt
	https://data.iana.org/time-zones/releases/tzdata${ICU4X_DATAGEN_TZDB_VER}.tar.gz
	https://github.com/unicode-org/lstm_word_segmentation/releases/download/${ICU4X_DATAGEN_LSTM_VER}/models.zip
		-> lstm_word_segmentation-${ICU4X_DATAGEN_LSTM_VER}-models.zip
"

IUSE_SYSTEM_LIBS="+system-harfbuzz +system-zstd"
IUSE="+X ${IUSE_SYSTEM_LIBS} bindist bundled-toolchain cups debug ffmpeg-chromium gtk4 +hangouts headless kerberos +lto +official pax-kernel pgo"
IUSE+=" +proprietary-codecs pulseaudio qt6 +rar +screencast selinux test +vaapi +wayland +widevine cpu_flags_ppc_vsx3"
IUSE+=" hardened openxr prebuilt-chromedriver-atoms"
RESTRICT="
	!bindist? ( bindist )
	!test? ( test )
	arm64? ( test )" # Tests require CFI, which requires LTO, which is broken on arm64 with LLVM 21.

REQUIRED_USE="
	!headless? ( || ( X wayland ) )
	pgo? ( X !wayland )
	screencast? ( wayland )
	ffmpeg-chromium? ( bindist proprietary-codecs )
	test? ( lto )
"

COMMON_X_DEPEND="
	x11-libs/libXcomposite:=
	x11-libs/libXcursor:=
	x11-libs/libXdamage:=
	x11-libs/libXfixes:=
	>=x11-libs/libXi-1.6.0:=
	x11-libs/libXrandr:=
	x11-libs/libXrender:=
	x11-libs/libXtst:=
	x11-libs/libxshmfence:=
"

# sys-libs/zlib: https://bugs.gentoo.org/930365; -ng is not compatible.
# We _could_ use the bundled minizip, but that's against policy.
COMMON_SNAPSHOT_DEPEND="
	>=dev-libs/libxml2-2.12.4:=[icu]
	dev-libs/nspr:=
	>=dev-libs/nss-3.26:=
	dev-libs/libxslt:=
	media-libs/fontconfig:=
	>=media-libs/freetype-2.11.0-r1:=
	system-harfbuzz? ( >=media-libs/harfbuzz-3:0=[icu(-)] )
	media-libs/libjpeg-turbo:=
	system-zstd? ( >=app-arch/zstd-1.5.5:= )
	>=media-libs/libwebp-0.4.0:=
	media-libs/mesa:=[gbm(+)]
	>=media-libs/openh264-2.6.0:=
	sys-libs/zlib:=
	!headless? (
		dev-libs/glib:2
		>=media-libs/alsa-lib-1.0.19:=
		pulseaudio? ( media-libs/libpulse:= )
		sys-apps/pciutils:=
		kerberos? ( virtual/krb5 )
		vaapi? ( >=media-libs/libva-2.7:=[X?,wayland?] )
		X? (
			x11-base/xorg-proto:=
			x11-libs/libX11:=
			x11-libs/libxcb:=
			x11-libs/libXext:=
		)
		x11-libs/libxkbcommon:=
		wayland? (
			screencast? ( media-video/pipewire:= )
			dev-libs/libffi:=
			dev-libs/wayland:=
		)
	)
"

COMMON_DEPEND="
	${COMMON_SNAPSHOT_DEPEND}
	app-arch/bzip2:=
	dev-libs/expat:=
	net-misc/curl[ssl]
	sys-apps/dbus:=
	media-libs/flac:=
	sys-libs/zlib:=[minizip]
	!headless? (
		>=app-accessibility/at-spi2-core-2.46.0:2
		media-libs/mesa:=[X?,wayland?]
		virtual/udev
		x11-libs/cairo:=
		x11-libs/gdk-pixbuf:2
		x11-libs/pango:=
		cups? ( >=net-print/cups-1.3.11:= )
		qt6? ( dev-qt/qtbase:6[gui,widgets] )
		X? ( ${COMMON_X_DEPEND} )
	)
"
RDEPEND="${COMMON_DEPEND}
	!www-client/chromium:0
	>=www-client/chromium-common-2
	!headless? (
		|| (
			x11-libs/gtk+:3[X?,wayland?]
			gui-libs/gtk:4[X?,wayland?]
		)
		qt6? ( dev-qt/qtbase:6[X?,wayland?] )
	)
	virtual/ttf-fonts
	selinux? ( sec-policy/selinux-chromium )
	bindist? (
		!ffmpeg-chromium? ( >=media-video/ffmpeg-6.1-r1:0/58.60.60[chromium] )
		ffmpeg-chromium? ( media-video/ffmpeg-chromium:${PV%%\.*} )
	)
"
# PipeWire is only needed with USE=screencast (see COMMON_DEPEND), thanks to enable_remoting=false.
DEPEND="${COMMON_DEPEND}
	!headless? (
		gtk4? ( gui-libs/gtk:4[X?,wayland?] )
		!gtk4? ( x11-libs/gtk+:3[X?,wayland?] )
	)
"

# For each LLVM slot, a dev-util/crubit-<Rust version>_p${CRUBIT_DATE} (this version's Crubit
# commit) for any Rust release that rust.eclass maps to the slot (within RUST_MIN_VER and
# RUST_MAX_VER), newest first, each together with its dev-lang/rust slot. Each Crubit depends on
# the Rust it is linked against anyway, but Portage picks the first || alternative whose own
# atoms are visible, without looking at their dependencies: with the Crubit alone, a visible
# Crubit for a masked Rust (1.100.0 while ~amd64, the newest for LLVM 23) was chosen over the
# one for a stable Rust (1.99.1, also LLVM 23), and the dependency then failed. With the Rust in
# the group, the newest Crubit whose Rust is visible is chosen. pkg_setup builds with the newest
# Rust whose Crubit is installed.
_chromium_crubit_dep() {
	local slot r list usedep=${CHROMIUM_RUST_API_FROM_CPP:+[rust-api-from-cpp]}
	for slot in "${LLVM_COMPAT[@]}"; do
		list=()
		for r in "${_RUST_SLOTS[@]}"; do
			# Releases only: no live or beta Rust.
			[[ ${r} == *9999* || ${r} == *beta* ]] && continue
			[[ ${_RUST_LLVM_MAP[${r}]} == "${slot}" ]] &&
				list+=( "( ~dev-util/crubit-${r}_p${CRUBIT_DATE}${usedep} dev-lang/rust:${r} )" )
		done
		[[ ${#list[@]} -gt 0 ]] || die "No Rust for LLVM ${slot} within RUST_MIN_VER/RUST_MAX_VER"
		echo "llvm_slot_${slot}? ( || ( ${list[*]} ) )"
	done
}

BDEPEND="
	${COMMON_SNAPSHOT_DEPEND}
	${PYTHON_DEPS}
	$(python_gen_any_dep '
		dev-python/setuptools[${PYTHON_USEDEP}]
		dev-python/pyparsing[${PYTHON_USEDEP}]
		!bundled-toolchain? ( dev-python/clang[${PYTHON_USEDEP}] )
	')
	>=app-arch/gzip-1.7
	app-arch/unzip
	!headless? (
		qt6? ( dev-qt/qtbase:6 )
	)
	!bundled-toolchain? ( $(llvm_gen_dep '
		llvm-core/clang:${LLVM_SLOT}
		llvm-core/llvm:${LLVM_SLOT}
		llvm-core/lld:${LLVM_SLOT}
		=dev-python/clang-${LLVM_SLOT}*
		official? (
			!ppc64? ( llvm-runtimes/compiler-rt-sanitizers:${LLVM_SLOT}[cfi] )
		) ')
		${RUST_DEPEND}
		$(_chromium_crubit_dep)
	)
	pgo? (
		>=dev-python/selenium-3.141.0
		>=dev-util/web_page_replay_go-20220314
	)
	>=dev-util/bindgen-0.72.1
	>=dev-build/gn-${GN_MIN_VER}
	${GN_BELOW_VER:+<dev-build/gn-${GN_BELOW_VER}}
	>=dev-lang/go-${GO_MIN_VER}
	app-alternatives/ninja
	dev-lang/perl
	>=dev-util/gperf-3.2
	dev-util/esbuild:${ESBUILD_VER}
	dev-lang/typescript:${TSGO_VER}
	dev-lang/typescript:${DEVTOOLS_TS_VER}
	dev-util/rollup:${ROLLUP_VER}
	dev-util/chromium-node-modules:${PV%%.*}
	dev-util/gnrt:${CHROMIUM_GNRT_SLOT:-${PV%%.*}}
	dev-util/chromium-rust-crates:${PV%%.*}
	dev-util/cddlconv:${CDDLCONV_VER}
	dev-libs/protobuf
	dev-vcs/git
	>=net-libs/nodejs-${NODE_VER}[inspector]
	sys-apps/hwdata
	>=sys-devel/bison-2.4.3
	dev-build/cmake
	amd64? ( dev-lang/nasm )
	dev-build/autoconf
	dev-build/automake
	sys-libs/zlib
	dev-lang/yasm
	dev-build/meson
	=dev-util/ragel-6.10*
	dev-util/glslang
	sys-devel/flex
	virtual/pkgconfig
	x11-misc/xdg-utils
"



[[ -n ${ICU4X_DATAGEN_CLDR_VER} ]] &&
	BDEPEND+=" dev-util/chromium-icu4x-datagen:${CHROMIUM_ICU4X_DATAGEN_SLOT:-${PV%%.*}}"

if ! has chromium_pkg_die ${EBUILD_DEATH_HOOKS}; then
	EBUILD_DEATH_HOOKS+=" chromium_pkg_die";
fi

DISABLE_AUTOFORMATTING="yes"
DOC_CONTENTS="
Some web pages may require additional fonts to display properly.
Try installing some of the following packages if some characters
are not displayed properly:
- media-fonts/arphicfonts
- media-fonts/droid
- media-fonts/ipamonafont
- media-fonts/noto
- media-fonts/ja-ipafonts
- media-fonts/takao-fonts
- media-fonts/wqy-microhei
- media-fonts/wqy-zenhei

To fix broken icons on the Downloads page, you should install an icon
theme that covers the appropriate MIME types, and configure this as your
GTK+ icon theme.

For native file dialogs in KDE, install kde-apps/kdialog.

To make password storage work with your desktop environment you may
have install one of the supported credentials management applications:
- app-crypt/libsecret (GNOME)
- kde-frameworks/kwallet (KDE)
If you have one of above packages installed, but don't want to use
them in Chromium, then add --password-store=basic to CHROMIUM_FLAGS
in /etc/chromium/default.
"

python_check_deps() {
	python_has_version "dev-python/setuptools[${PYTHON_USEDEP}]" || return 1
	# V8 metagen uses the libclang Python bindings (see src_configure)
	if use !bundled-toolchain; then
		python_has_version "dev-python/clang[${PYTHON_USEDEP}]" || return 1
	fi
}

pre_build_checks() {
	# Check build requirements: bugs #471810, #541816, #914220
	# We're going to start doing maths here on the size of an unpacked source tarball,
	# this should make updates easier as chromium continues to balloon in size.
	# xz -l /var/cache/distfiles/chromium-${CHROMIUM_TARBALL_PV}*.tar.xz
	local base_disk=9 # Round up
	use test && base_disk=$((base_disk + 5))
	local extra_disk=1 # Always include a little extra space
	local memory=4
	tc-is-cross-compiler && extra_disk=$((extra_disk * 2))
	if use lto || use pgo; then
		memory=$((memory * 2 + 1))
		tc-is-cross-compiler && extra_disk=$((extra_disk * 2)) # Double the requirements
		use pgo && extra_disk=$((extra_disk + 4))
	fi
	if is-flagq '-g?(gdb)?([1-9])'; then
		if use custom-cflags; then
			extra_disk=$((extra_disk + 5))
		fi
		memory=$((memory * 2))
	fi
	local CHECKREQS_MEMORY="${memory}G"
	local CHECKREQS_DISK_BUILD="$((base_disk + extra_disk))G"
	check-reqs_${EBUILD_PHASE_FUNC}
}

# The kept build tree (CHROMIUM_BUILD_DIR): files/chromium-build-tree.py, with Portage's Python
# (its locks).
chromium_build_tree_py() {
	PYTHONPATH="${PORTAGE_PYTHONPATH:-${PORTAGE_PYM_PATH}}" "${PORTAGE_PYTHON:-python3}" -B \
		"${FILESDIR}/chromium-build-tree.py" "$@" || die "chromium-build-tree.py $1 failed"
}

# The kept build tree is outside WORKDIR: let the phases write there.
chromium_build_tree_addwrite() {
	if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
		addwrite "${CHROMIUM_BUILD_TREE}"
	fi
}

# The toolchain the objects are built with, for the kept build tree: ninja doesn't see a new
# version of it (in the same LLVM or Rust slot).
chromium_toolchain_id() {
	if use bundled-toolchain; then
		echo "bundled Clang ${BUNDLED_CLANG_VER}, Rust ${BUNDLED_RUST_VER}"
	else
		echo "$(${CC} --version | head -n1); $(ld.lld --version | head -n1); $("$(get_rust_prefix)bin/rustc" --version)"
	fi
}

# ninja in the source tree: with a kept build tree, settle the sources' timestamps first. Every
# file is looked at in the build's first run (after the in-place regenerations of
# chromium_regenerate; not again for PGO's second phase), then those written since the last run.
# chromium_build_tree_bootstrap: files that a tool built in this run regenerates in place (see
# chromium-build-tree.py's --bootstrap).
chromium_eninja() {
	if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
		local settle=( settle "${CHROMIUM_BUILD_TREE}/build" "${S}" )
		if [[ ! -e ${T}/.build-tree-settled ]]; then
			settle+=( --full "${S}/${CHROMIUM_OUT}/build.ninja" )
		fi
		if [[ -n ${chromium_build_tree_bootstrap[*]} ]]; then
			settle+=( --bootstrap "${chromium_build_tree_bootstrap[@]}" )
		fi
		chromium_build_tree_py "${settle[@]}"
		touch "${T}/.build-tree-settled" || die
	fi
	eninja "$@"
}

chromium-llm_pkg_pretend() {
	if [[ ${MERGE_TYPE} != binary ]]; then
		# The pre_build_checks are all about compilation resources, no need to run it for a binpkg
		pre_build_checks
	fi

	if use headless; then
		local headless_unused_flags=("cups" "kerberos" "pulseaudio" "qt6" "vaapi" "wayland")
		for myiuse in ${headless_unused_flags[@]}; do
			use ${myiuse} && ewarn "Ignoring USE=${myiuse}, USE=headless is set."
		done
	fi

	if ! use bindist && use ffmpeg-chromium; then
		ewarn "Ignoring USE=ffmpeg-chromium, USE=bindist is not set."
	fi
}

chromium-llm_pkg_setup() {
	if [[ ${MERGE_TYPE} != binary ]]; then
		# The build tools the regeneration steps make are built with the user's own compiler
		# and flags (see chromium_tool_env): keep them, before CC and CXX become clang (below)
		# and the flags are cleaned up for Chromium (chromium_filter_flags).
		CHROMIUM_TOOL_CC=$(tc-getBUILD_CC)
		CHROMIUM_TOOL_CXX=$(tc-getBUILD_CXX)
		if tc-is-cross-compiler; then
			CHROMIUM_TOOL_CFLAGS=${BUILD_CFLAGS} CHROMIUM_TOOL_CXXFLAGS=${BUILD_CXXFLAGS}
			CHROMIUM_TOOL_CPPFLAGS=${BUILD_CPPFLAGS} CHROMIUM_TOOL_LDFLAGS=${BUILD_LDFLAGS}
		else
			CHROMIUM_TOOL_CFLAGS=${CFLAGS} CHROMIUM_TOOL_CXXFLAGS=${CXXFLAGS}
			CHROMIUM_TOOL_CPPFLAGS=${CPPFLAGS} CHROMIUM_TOOL_LDFLAGS=${LDFLAGS}
		fi

		# The pre_build_checks are all about compilation resources, no need to run it for a binpkg
		pre_build_checks

		# LTO is selected with USE=lto (Chromium's ThinLTO, set up by GN), not by -flto in CFLAGS.
		local want_lto="false"
		use lto && want_lto="true"

		# The linux:unbundle toolchain in GN grabs CC, CXX, CPP (etc) from the environment
		# We'll set these to clang here then use llvm-utils functions to very explicitly set these
		# to a sane value.
		# This is effectively the 'force-clang' path if GCC support is re-added.
		if use !bundled-toolchain; then
			# Whichever LLVM eclass rust.eclass inherited (see the inherit above).
			if declare -F llvm-r2_pkg_setup >/dev/null; then
				llvm-r2_pkg_setup
			else
				llvm-r1_pkg_setup
			fi
			# The newest Rust of the LLVM slot whose Crubit is installed (see
			# _chromium_crubit_dep), unless the user picked one with ERUST_SLOT_OVERRIDE.
			local ERUST_SLOT_OVERRIDE=${ERUST_SLOT_OVERRIDE} ERUST_TYPE_OVERRIDE=${ERUST_TYPE_OVERRIDE}
			local crubit_usedep=${CHROMIUM_RUST_API_FROM_CPP:+[rust-api-from-cpp]}
			if [[ -z ${ERUST_SLOT_OVERRIDE} ]]; then
				local r
				for r in "${_RUST_SLOTS[@]}"; do
					[[ ${r} == *9999* || ${r} == *beta* ]] && continue
					[[ ${_RUST_LLVM_MAP[${r}]} == "${LLVM_SLOT}" ]] || continue
					if has_version -b "~dev-util/crubit-${r}_p${CRUBIT_DATE}${crubit_usedep}"; then
						ERUST_SLOT_OVERRIDE=${r} ERUST_TYPE_OVERRIDE=source
						break
					fi
				done
				[[ -n ${ERUST_SLOT_OVERRIDE} ]] ||
					die "No dev-util/crubit-<Rust>_p${CRUBIT_DATE}${crubit_usedep} is installed for a Rust of LLVM ${LLVM_SLOT}"
			fi
			rust_pkg_setup

			# Crubit (cc_bindings_from_rs, upstream's C++ bindings generator for Rust code;
			# needed by e.g. Blink's font format check and the Web Bundle parser) is a
			# rustc driver: it must be linked against the very same dev-lang/rust build
			# whose rustc and stdlib we use, and be the Crubit commit this version pins
			# (dev-util/crubit-<Rust version>_p${CRUBIT_DATE}, each in its own slot).
			if [[ ${RUST_TYPE} != source ]]; then
				eerror "dev-util/crubit is built against dev-lang/rust, but Rust ${RUST_SLOT} (${RUST_TYPE}) was selected."
				eerror "Install dev-lang/rust:${RUST_SLOT}, or select another Rust with ERUST_SLOT_OVERRIDE/ERUST_TYPE_OVERRIDE."
				die "Crubit requires dev-lang/rust (not rust-bin)"
			fi
			CRUBIT_PV="${RUST_SLOT}_p${CRUBIT_DATE}"
			if ! has_version -b "~dev-util/crubit-${CRUBIT_PV}${crubit_usedep}"; then
				eerror "dev-util/crubit-${CRUBIT_PV}${crubit_usedep} is required to build with Rust ${RUST_SLOT}."
				eerror "Install it, or select a Rust slot that has it with ERUST_SLOT_OVERRIDE."
				die "dev-util/crubit-${CRUBIT_PV} is not installed"
			fi
			local crubit_bin="${BROOT}/usr/lib/crubit/${CRUBIT_PV}/bin/cc_bindings_from_rs"
			[[ -x ${crubit_bin} ]] ||
				die "${crubit_bin} is missing; reinstall dev-util/crubit:${CRUBIT_PV}"
			"${crubit_bin}" --help >/dev/null ||
				die "cc_bindings_from_rs does not run; rebuild dev-util/crubit:${CRUBIT_PV} (dev-lang/rust:${RUST_SLOT} was probably rebuilt; emerge @preserved-rebuild does it when preserve-libs is on)"
			if [[ -n ${CHROMIUM_RUST_API_FROM_CPP} ]]; then
				crubit_bin="${BROOT}/usr/lib/crubit/${CRUBIT_PV}/bin/rs_bindings_from_cc"
				[[ -x ${crubit_bin} ]] ||
					die "${crubit_bin} is missing; reinstall dev-util/crubit:${CRUBIT_PV} with USE=rust-api-from-cpp"
				"${crubit_bin}" --help >/dev/null ||
					die "rs_bindings_from_cc does not run; rebuild dev-util/crubit:${CRUBIT_PV}"
				[[ -f ${BROOT}/usr/lib/crubit/${CRUBIT_PV}/clang-resource-dir/include/stddef.h ]] ||
					die "rs_bindings_from_cc's Clang builtin headers (${BROOT}/usr/lib/crubit/${CRUBIT_PV}/clang-resource-dir) are missing; reinstall dev-util/crubit:${CRUBIT_PV}"
			fi

			if tc-ld-is-mold; then
				ewarn "Mold is currently not supported, it will not be used"
			fi

			# Forcing clang; respect llvm_slot_x to enable selection of impl via LLVM_COMPAT
			AR=llvm-ar
			CPP="${CHOST}-clang++-${LLVM_SLOT} -E"
			NM=llvm-nm
			CC="${CHOST}-clang-${LLVM_SLOT}"
			CXX="${CHOST}-clang++-${LLVM_SLOT}"
		fi

		# LTO in Chromium means LLVM ThinLTO, if GCC support is re-added
		# We'll need to handle that here too.
		use_lto="false"
		local lto_usable="true"
		if [[ "$want_lto" == "true" ]]; then
			if use arm64 && [[ "${LLVM_SLOT}" -lt 22 ]]; then
				einfo "LTO is broken with LLVM 21 on arm64, ignoring USE=lto."
				lto_usable="false"
			else
				use_lto="true"
			fi
		fi
		# GN sets up (Thin)LTO itself; -flto in CFLAGS would only slow the build down.
		filter-lto

		if [[ "$use_lto" == "false" ]] && use official && [[ "$lto_usable" == "true" ]]; then
			einfo "USE=official selected without USE=lto."
			einfo "It is _highly_ recommended that LTO be enabled for performance reasons"
			einfo "and to be consistent with the upstream \"official\" build optimisations."
		fi

		if [[ "$use_lto" == "false" ]] && use test; then
			die "Tests require CFI which requires LTO"
		fi

		export use_lto

		if tc-is-cross-compiler; then
			use pgo && die "The pgo USE flag cannot be used when cross-compiling"
			CPP="${CBUILD}-clang++-${LLVM_SLOT} -E"
		fi

		# I hate doing this but upstream Rust have yet to come up with a better solution for
		# us poor packagers. Required for Split LTO units, which are required for CFI,
		# and for Crubit (a rustc driver) and the unstable features its support crates use.
		export RUSTC_BOOTSTRAP=1

		# Sanity checks for development convenience
		if ver_test $(gn --version || die) -lt ${GN_MIN_VER}; then
			die "dev-build/gn >= ${GN_MIN_VER} is required to build this Chromium"
		fi
		if [[ -n ${GN_BELOW_VER} ]] && ver_test $(gn --version || die) -ge ${GN_BELOW_VER}; then
			die "dev-build/gn < ${GN_BELOW_VER} is required to build this Chromium (see GN_BELOW_VER)"
		fi

		# Sometimes, when adding a new LLVM slot, devs (me) forget to install an appropriate lld.
		if tc-ld-is-lld; then
			local lld_ver=$(ld.lld --version | awk '{split($2,a,"."); print a[1]}' || die "Failed to check lld version")
			if [[ ${lld_ver} -lt ${LLVM_SLOT} ]]; then
				die "Your lld version (${lld_ver}) is too old for the selected LLVM slot (${LLVM_SLOT}). Please install a newer lld or select an older LLVM slot."
			fi
		fi

		# The kept build tree (CHROMIUM_BUILD_DIR), now that the toolchain's slots are known.
		if [[ -n ${CHROMIUM_BUILD_DIR} ]]; then
			local MAJOR=${PV%%.*}
			eval "CHROMIUM_BUILD_TREE=\"${CHROMIUM_BUILD_DIR}\""
			S="${CHROMIUM_BUILD_TREE}/src"
		fi
		if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
			local tree_owner=
			[[ -f ${CHROMIUM_BUILD_TREE}/build/owner ]] && tree_owner=$(<"${CHROMIUM_BUILD_TREE}/build/owner")
			if [[ -d ${CHROMIUM_BUILD_TREE}/build/Release ]]; then
				einfo "Building in the kept build tree ${CHROMIUM_BUILD_TREE} (CHROMIUM_BUILD_DIR):"
				einfo "reusing what ${tree_owner:+${tree_owner##*/} }built there, rebuilding only what changed."
			else
				einfo "Building in a new kept build tree ${CHROMIUM_BUILD_TREE} (CHROMIUM_BUILD_DIR):"
				einfo "a full build, kept for the next build of ${PV%%.*}."
			fi
			addwrite "${CHROMIUM_BUILD_TREE}"
			mkdir -p "${CHROMIUM_BUILD_TREE}" || die
			# The phases after pkg_setup run as the build user (FEATURES=userpriv).
			if [[ ${EUID} == 0 ]] && has userpriv ${FEATURES}; then
				chown "${PORTAGE_BUILD_USER:-portage}:${PORTAGE_BUILD_GROUP:-portage}" "${CHROMIUM_BUILD_TREE}" || die
			fi
			# Another build using it (Portage still locks its build directory; see claim in
			# files/chromium-build-tree.py, which isn't there yet in pkg_setup)?
			if [[ -n ${tree_owner} && ${tree_owner} != "${PORTAGE_BUILDDIR}" ]]; then
				PYTHONPATH="${PORTAGE_PYTHONPATH:-${PORTAGE_PYM_PATH}}" "${PORTAGE_PYTHON:-python3}" -B -c '
import os, sys, portage.locks
from portage.exception import TryAgain
try:
    portage.locks.unlockdir(portage.locks.lockdir(sys.argv[1], flags=os.O_NONBLOCK))
except TryAgain:
    sys.exit(3)
' "${tree_owner}" 2>/dev/null
				if [[ $? == 3 ]]; then
					ewarn "The build in ${tree_owner} uses ${CHROMIUM_BUILD_TREE}:"
					ewarn "this one will wait until it is done before unpacking."
				fi
			fi
			local tc_id tc_f
			tc_id=$(chromium_toolchain_id) || die
			tc_f="${CHROMIUM_BUILD_TREE}/build/toolchains"
			if [[ -f ${tc_f} ]] && grep -qvxF "${tc_id}" "${tc_f}"; then
				ewarn "The kept build tree has objects built with another toolchain, which ninja doesn't rebuild:"
				while IFS= read -r tc_f; do
					ewarn "  ${tc_f}"
				done < "${tc_f}"
				ewarn "This build uses: ${tc_id}"
				ewarn "For a full build, delete ${CHROMIUM_BUILD_TREE}/build first."
			fi
		fi
	fi

	chromium_suid_sandbox_check_kernel_config
}

chromium-llm_src_unpack() {
	if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
		# The kept build tree: replace the last build's sources (its build/ stays).
		addwrite "${CHROMIUM_BUILD_TREE}"
		mkdir -p "${CHROMIUM_BUILD_TREE}/build" || die
		# Here, not in pkg_setup: FILESDIR is only there in the src_* phases.
		chromium_build_tree_py claim "${CHROMIUM_BUILD_TREE}/build" "${PORTAGE_BUILDDIR}"
		# (Its contents: src/ may be a mount point.)
		if [[ -d ${S} ]]; then
			einfo "Removing the last build's sources from ${S} ..."
			find "${S}" -mindepth 1 -maxdepth 1 -exec rm -rf {} + || die
		fi
	fi
	# The tarball's chromium-<version>/ is S (src/).
	mkdir -p "${S}" || die
	local tarball=chromium-${CHROMIUM_TARBALL_PV}-lite.tar.xz
	[[ ${CHROMIUM_TARBALL_SOURCE} == linux-tarballs ]] && tarball=chromium-${CHROMIUM_TARBALL_PV}-linux.tar.xz
	einfo "Unpacking ${tarball} to ${S} ..."
	tar -xf "${DISTDIR}/${tarball}" --strip-components=1 -C "${S}" ||
		die "Failed to unpack ${tarball}"
	unpack polymer-${POLYMER_VER}.gh.tar.gz shadycss-${SHADYCSS_COMMIT}.gh.tar.gz
	unpack perfect-hash-${ANGLE_PERFECT_HASH_VER}.tar.gz
	unpack Vulkan-Headers-${SWS_VULKAN_HEADERS_COMMIT}.gh.tar.gz Vulkan-Headers-${SWS_VIDEO_HEADERS_COMMIT}.gh.tar.gz \
		Vulkan-Hpp-${SWS_VULKAN_HPP_COMMIT}.gh.tar.gz tinyxml2-${SWS_TINYXML2_COMMIT}.gh.tar.gz
	use amd64 && unpack llvm-mirror-${SWS_LLVM_COMMIT}.gh.tar.gz
	use openxr && unpack OpenXR-SDK-Source-${OPENXR_VER}.tar.gz
	unpack wuffs-${WUFFS_COMMIT}.gh.tar.gz
	unpack simdutf-${SIMDUTF_COMMIT}.gh.tar.gz
	use system-harfbuzz || unpack packtab-${HB_PACKTAB_VER}.tar.gz
	if use !prebuilt-chromedriver-atoms; then
		# Only the JavaScript the atoms are built from (and Selenium's file generator).
		einfo "Unpacking Selenium's JavaScript ..."
		tar -xzf "${DISTDIR}/selenium-${SELENIUM_COMMIT}.gh.tar.gz" -C "${WORKDIR}" \
			"selenium-${SELENIUM_COMMIT}/javascript" "selenium-${SELENIUM_COMMIT}/third_party/closure" ||
			die "Failed to unpack Selenium's JavaScript"
	fi
	# These should only be required when we're not using the official toolchain
	if use !bundled-toolchain; then
		unpack chromium-patches-copium-${COPIUM_COMMIT:0:10}.tar.gz
	fi

	use pgo && unpack chromium-profiler-0.2.tar

	if use test; then
		# This just contains a bunch of font files that need to be unpacked (or moved) to the correct location.
		local testfonts_dir="${S}/third_party/test_fonts/test_fonts"
		local testfonts_tar="${DISTDIR}/chromium-testfonts-${TEST_FONT:0:10}.tar.gz"
		einfo "Unpacking test fonts ..."
		tar xf "${testfonts_tar}" -C "${testfonts_dir}" || die "Failed to unpack testfonts"
	fi

	# We need to manually unpack this since M126 else we'd unpack one toolchain over the other.
	# Since we're doing that anyway let's unpack to sensible locations to make symlink creation easier.
	if use bundled-toolchain; then
		einfo "Unpacking bundled Clang ..."
		mkdir -p "${WORKDIR}"/clang || die "Failed to create clang directory"
		tar xf "${DISTDIR}/chromium-clang-${BUNDLED_CLANG_VER}.tar.xz" -C "${WORKDIR}/clang" || die "Failed to unpack Clang"
		einfo "Unpacking bundled Rust ..."
		local rust_dir="${WORKDIR}/rust-toolchain"
		mkdir -p "${rust_dir}" || die "Failed to create rust toolchain directory"
		tar xf "${DISTDIR}/chromium-rust-toolchain-${RUST_SHORT_HASH}-${BUNDLED_CLANG_VER%-*}.tar.xz" -C "${rust_dir}" ||
			die "Failed to unpack Rust"
	fi

	if use ppc64; then
		unpack chromium-openpower-${PPC64_HASH:0:10}.tar.bz2
	fi
}

remove_compiler_builtins() {
	# We can't use the bundled compiler builtins with the system toolchain
	# We used to `grep` then `sed`, but it was indirect. Combining the two into a single
	# `awk` command is more efficient and lets us document the logic more clearly.

	local pattern='    configs += [ "//build/config/clang:compiler_builtins" ]'
	local target='build/config/compiler/BUILD.gn'

	local tmpfile
	tmpfile=$(mktemp) || die "Failed to create temporary file."

	if awk -v pat="${pattern}" '
	BEGIN {
		match_found = 0
	}

	# If the delete countdown is active, decrement it and skip to the next line.
	d > 0 { d--; next }

	# If the current line matches the pattern...
	$0 == pat {
		match_found = 1   # ...set our flag to true.
		d = 2             # Set delete counter for this line and the next two.
		prev = ""         # Clear the buffered previous line so it is not printed.
		next
	}

	# For any other line, print the buffered previous line.
	NR > 1 { print prev }

	# Buffer the current line to be printed on the next cycle.
	{ prev = $0 }

	END {
		# Print the last line if it was not part of a deleted block.
		if (d == 0) { print prev }

		# If the pattern was never found, exit with a failure code.
		if (match_found == 0) {
		exit 1
		}
	}
	' "${target}" > "${tmpfile}"; then
		# AWK SUCCEEDED (exit code 0): The pattern was found and edited.
		# This is to avoid gawk's `-i inplace` option which users complain about.
		mv "${tmpfile}" "${target}"
	else
		# AWK FAILED (exit code 1): The pattern was not found.
		rm -f "${tmpfile}"
		die "Awk patch failed: Pattern not found in ${target}."
	fi
}

chromium-llm_src_prepare() {
	chromium_build_tree_addwrite

	# A _pre of a tag without a tarball: upgrade the ${CHROMIUM_TARBALL_PV} tarball to the tag
	# first (see the patch's header).
	local tag=${PV%%_*}
	if [[ ${CHROMIUM_TARBALL_PV} != "${tag}" ]]; then
		einfo "Upgrading the ${CHROMIUM_TARBALL_PV} sources to ${tag} ..."
		git apply --whitespace=nowarn "${FILESDIR}/chromium-${CHROMIUM_TARBALL_PV}-to-${tag}.patch" ||
			die "Failed to upgrade the sources to ${tag}"
		local version
		version=$(source chrome/VERSION && echo "${MAJOR}.${MINOR}.${BUILD}.${PATCH}") ||
			die "Failed to read chrome/VERSION"
		[[ ${version} == "${tag}" ]] || die "chrome/VERSION says ${version} after upgrading, expected ${tag}"
	fi
	local fix
	for fix in "${CHROMIUM_FIXES[@]}"; do
		git apply --whitespace=nowarn "${FILESDIR}/${fix}" || die "Failed to apply ${fix}"
	done

	# Calling this here supports resumption via FEATURES=keepwork
	python_setup

	# The files the upgrade and fix patches changed, as they are now: upstream's own changes,
	# which the move of the checked-in generated files (below) allows.
	local upstream_patched=()
	if [[ ${CHROMIUM_TARBALL_PV} != "${tag}" || ${#CHROMIUM_FIXES[@]} -gt 0 ]]; then
		upstream_patched=( "${T}/upstream-patched" )
		{
			[[ ${CHROMIUM_TARBALL_PV} != "${tag}" ]] &&
				echo "${FILESDIR}/chromium-${CHROMIUM_TARBALL_PV}-to-${tag}.patch"
			printf '%s\n' "${CHROMIUM_FIXES[@]/#/${FILESDIR}/}"
		} | "${EPYTHON}" -B "${FILESDIR}/chromium-move-generated.py" --record "${S}" "${upstream_patched[0]}" ||
			die "Failed to record the files of the upstream patches"
	fi

	# We'll fill this in as we go. Patches go in chromium-patches.
	local PATCHES=()

	PATCHES+=(
		"${FILESDIR}/chromium-patches-${PV%%.*}/common/"
		"${CHROMIUM_PATCHES[@]/#/${FILESDIR}/}"
	)

	# So many fontconfig magic numbers to cover
	# TODO: once upstream roll to 2.18.2+ set that as our minimum and remove this logic.
	# <=2.17.1 -> 9
	# >2.17.1 && <2.18.2 -> 11
	# >=2.18.2 -> 12
	local fontconfig_cache_magic=9
	if has_version ">=media-libs/fontconfig-2.18.2"; then
		fontconfig_cache_magic=12
	elif has_version ">media-libs/fontconfig-2.17.1"; then
		fontconfig_cache_magic=11
	fi

	sed -E -i \
		-e "s#(fb5c91b2895aa445d23aebf7f9e2189c-le64\.cache-)(9|10|11|12)#\1${fontconfig_cache_magic}#g" \
		third_party/test_fonts/fontconfig/BUILD.gn || die "Failed to set fontconfig cache magic in BUILD.gn"

	sed -E -i \
		-e "s#(kCacheKey \+ \"/-le64\.cache-)(9|10|11|12)(\")#\1${fontconfig_cache_magic}\3#g" \
		-e "s#(kCacheKey \+ \"-le64\.cache-)(9|10|11|12)(\")#\1${fontconfig_cache_magic}\3#g" \
		third_party/test_fonts/fontconfig/generate_fontconfig_caches.cc || \
			die "Failed to set fontconfig cache magic in generate_fontconfig_caches.cc"

	if use bundled-toolchain; then
		# We need to symlink the toolchain into the expected location
		einfo "Symlinking Clang toolchain to expected location ..."
		mkdir -p third_party/llvm-build/ || die "Failed to create llvm-build directory"
		# the 'Chromium Linux Tarballs' seem to already have 'Release+Asserts/{lib,bin}'; not sure if this is an
		# upstream change - we're using the same scripts to build, theoretically. We'll still attempt to create
		# llvm-build, but we'll rm Release+Asserts and symlink directly.
		if [[ -d third_party/llvm-build/Release+Asserts ]]; then
			rm -r third_party/llvm-build/Release+Asserts || die "Failed to remove third_party/llvm-build/Release+Asserts"
		fi
		ln -s "${WORKDIR}"/clang third_party/llvm-build/Release+Asserts || die "Failed to bundle Clang"
		einfo "Symlinking Rust toolchain to expected location ..."
		# As above, so below
		if [[ -d third_party/rust-toolchain ]]; then
			rm -r third_party/rust-toolchain || die "Failed to remove third_party/rust-toolchain"
		fi
		ln -s "${WORKDIR}"/rust-toolchain third_party/rust-toolchain || die "Failed to bundle rust"
		cp "${WORKDIR}"/rust-toolchain/VERSION \
			"${WORKDIR}"/rust-toolchain/INSTALLED_VERSION || die "Failed to set rust version"
	else
		# We don't need our toolchain patches if we're using the official toolchain

		# Copium patches go here.
		PATCHES+=(
			"${CHROMIUM_COPIUM_PATCHES[@]/#/${WORKDIR}/copium/}"
		)

		# Automate conditional application of chromium-patches
		# The directory structure is expected to be something like:
		# chromium-patches-145/
		# ├── toolchain/
		# │   ├── cr123-foo.patch
		# │   └── cr135-bar.patch
		# ├── llvm/
		# │   ├── cr144-baz.patch
		# │   └── lt-23/
		# │       └── cr145-bleeding-edge-llvm-feature.patch
		# Where `lt-23` means "apply this patch if the LLVM version is less than 23".
		# Only categories in `slot_map` will be checked for version constraints.
		shopt -s nullglob
		local -A slot_map=( [llvm]="${LLVM_SLOT}" [rust]="${RUST_SLOT}" )

		for category in "${FILESDIR}/chromium-patches-${PV%%.*}"/*/; do
			local category_name="${category%/}"
			category_name="${category_name##*/}"

			# Skip arch-specific categories
			if [[ "${category_name}" == "ppc64le" ]]; then
				use ppc64 || continue
			fi

			# We applied common patches above, no need to apply them again here
			[[ "${category_name}" == "common" ]] && continue

			# Unconditional patches for this category
			local category_patches=( "${category}"*.patch )
			[[ ${#category_patches[@]} -gt 0 ]] && PATCHES+=( "${category}" )

			# Version-constrained subdirectories (e.g., llvm/lt-23/)
			for constraint_dir in "${category}"*/; do
				local dir_name="${constraint_dir%/}"
				dir_name="${dir_name##*/}"
				if [[ "${dir_name}" =~ ^lt-(.*)$ && -v slot_map[${category_name}] ]]; then
					ver_test "${slot_map[${category_name}]}" -lt "${BASH_REMATCH[1]}" &&
						PATCHES+=( "${constraint_dir}" )
				fi
			done
		done

		shopt -u nullglob

		# Strictly speaking this doesn't need to be gated (no bundled toolchain for ppc64); it keeps the logic together
		if use ppc64; then
			local patchset_dir="${WORKDIR}/openpower-patches-${PPC64_HASH}/patches"
			# patch causes build errors on 4K page systems (https://bugs.gentoo.org/show_bug.cgi?id=940304)
			local page_size_patch="ppc64le/third_party/use-sysconf-page-size-on-ppc64.patch"
			local isa_3_patch="ppc64le/core/baseline-isa-3-0.patch"
			# Apply the OpenPOWER patches (check for page size and isa 3.0)
			openpower_patches=( $(grep -E "^ppc64le|^upstream" "${patchset_dir}/series" | grep -v "${page_size_patch}" |
				grep -v "${isa_3_patch}" || die) )
			for patch in "${openpower_patches[@]}"; do
				PATCHES+=( "${patchset_dir}/${patch}" )
			done
			if [[ $(getconf PAGESIZE) == 65536 ]]; then
				PATCHES+=( "${patchset_dir}/${page_size_patch}" )
			fi
			# We use vsx3 as a proxy for 'want isa3.0' (POWER9)
			if use cpu_flags_ppc_vsx3 ; then
				PATCHES+=( "${patchset_dir}/${isa_3_patch}" )
			fi
		fi

		PATCHES+=( "${CHROMIUM_TOOLCHAIN_PATCHES[@]/#/${FILESDIR}/}" )

		remove_compiler_builtins

		# We can't rely on the eselect'd Rust to actually include rustfmt, so we'll point to the selected slot specifically.
		local suffix=""
		if [[ "${RUST_TYPE}" == "binary" ]]; then
			suffix="-bin-${RUST_SLOT}"
		else
			suffix="-${RUST_SLOT}"
		fi
		sed -i "s|/bin/rustfmt|/bin/rustfmt${suffix}|g" build/rust/rust_bindgen_generator.gni ||
			die "Failed to update rustfmt path"

	fi

	if use hardened; then
		PATCHES+=(
			"${CHROMIUM_HARDENED_PATCHES[@]/#/${FILESDIR}/}"
		)
	fi

	default

	# v8.h without V8's version macros (chromium-158-v8-h-without-version.patch): code that
	# used them through v8.h no longer compiles, but an #if on them would silently see 0. So every
	# C/C++ file that names one (also put together at its underscores, pasted or as a macro's
	# arguments) must include v8-version.h or v8-version-string.h itself.
	if ! grep -q '^#include "v8-version.h"' v8/include/v8.h; then
		einfo "Checking that V8's version macros are only used with v8-version.h ..."
		local v8_ver_re= v8_ver_name v8_ver_part v8_ver_alt f v8_ver_bad=()
		for v8_ver_name in MAJOR_VERSION MINOR_VERSION BUILD_NUMBER PATCH_LEVEL IS_CANDIDATE_VERSION; do
			v8_ver_alt=V8
			for v8_ver_part in ${v8_ver_name//_/ }; do
				v8_ver_alt+="(_|_?[[:space:]]*(##|,)[[:space:]]*_?)${v8_ver_part}"
			done
			v8_ver_re+="${v8_ver_re:+|}${v8_ver_alt}"
		done
		grep -rlZE --include='*.'{h,hh,hpp,hxx,inc,inl,def,c,cc,cpp,cxx,m,mm} -- "${v8_ver_re}" . \
			> "${T}/v8-version-users" || [[ $? == 1 ]] || die "Failed to search for V8's version macros"
		while IFS= read -r -d '' f; do
			f=${f#./}
			[[ ${f} == v8/include/v8-version.h ]] && continue
			grep -qE '^[[:space:]]*#[[:space:]]*include[[:space:]]*["<]([^">]*/)?v8-version(-string)?\.h[">]' \
				"${f}" || v8_ver_bad+=( "${f}" )
		done < "${T}/v8-version-users"
		[[ ${#v8_ver_bad[@]} == 0 ]] ||
			die "V8's version macros without v8-version.h (see chromium-158-v8-h-without-version.patch): ${v8_ver_bad[*]}"
	fi

	# third_party/.clang-format-ignore ("**") makes clang-format silently skip every file under
	# third_party (no output, success), so the generators below that format their output with it
	# would leave it unformatted. It's only for Chromium's own presubmit tooling, and the unbundling
	# (chromium_unbundle) deletes it anyway.
	rm third_party/.clang-format-ignore || die

	# The ebuild's, for the files its Crubit patch adds or changes.
	use bundled-toolchain || [[ -n ${CHROMIUM_UPSTREAM_CRUBIT} ]] || chromium_crubit_rustfmt "${suffix}"

	# Generated code and data in the vendored Rust crates (syn's visitors, Unicode tables,
	# fontations' table code, ICU4X's baked data, time zone data, ...): dev-util/chromium-rust-crates
	# regenerates them with their upstream generators, at the paths of the files they replace.
	einfo "Copying the regenerated files of the vendored Rust crates ..."
	local crates_dir="${BROOT}/usr/lib/chromium-rust-crates/${PV%%.*}" crate_dir crate_ver crate_file
	local crates_vendor="third_party/rust/chromium_crates_io/vendor"
	[[ -f ${crates_dir}/VERSIONS ]] || die "Expected to find ${crates_dir}/VERSIONS, but it does not exist."
	while read -r crate_dir crate_ver; do
		grep -qx "version = \"${crate_ver}\"" "${crates_vendor}/${crate_dir}/Cargo.toml" ||
			die "Version mismatch in ${crate_dir}: dev-util/chromium-rust-crates has ${crate_ver}"
	done < "${crates_dir}/VERSIONS" || die
	# Every file replaces one of the crates', and nothing in a directory that is generated as a
	# whole (or in its files matching a pattern) is left over.
	while read -r crate_file; do
		[[ -f ${crates_vendor}/${crate_file} ]] ||
			die "dev-util/chromium-rust-crates has ${crate_file}, which ${crates_vendor} does not"
	done < <(cd "${crates_dir}/vendor" && find . -type f -printf '%P\n' || die)
	local crate_pat
	while read -r crate_dir crate_pat; do
		while read -r crate_file; do
			[[ -f ${crates_dir}/vendor/${crate_dir}/${crate_file} ]] ||
				die "${crates_vendor}/${crate_dir}/${crate_file} is not regenerated by dev-util/chromium-rust-crates"
		done < <(cd "${crates_vendor}/${crate_dir}" && find . -type f -name "${crate_pat:-*}" -printf '%P\n' || die)
	done < "${crates_dir}/DIRS" || die
	cp -r "${crates_dir}/vendor/." "${crates_vendor}/" || die "Failed to copy the regenerated crate files"

	# Sanity check esbuild version before we start removing files.
	# We _could_ patch the version check out - in theory esbuild upstream are being super conservative after
	# arch(AUR) packaged an `esbuild` binary and set ESBUILD_BINARY_PATH=/usr/bin/esbuild, causing much breakage,
	# but this is fine too and exactly matches what upstream are expecting.
	# https://github.com/evanw/esbuild/issues/2894
	local esbuild_js="${S}/third_party/devtools-frontend/src/node_modules/esbuild/lib/main.js"
	local found
	found=$(awk -F'"' '/if \(binaryVersion !==/ {print $2}' "${esbuild_js}")
	if [[ "${found}" != "${ESBUILD_VER}" ]]; then
		die "esbuild version mismatch: expected ${ESBUILD_VER}, found ${found}"
	fi

	# Likewise for the TypeScript 7 compiler (tsgo) used for all WebUI and
	# DevTools TypeScript; its prebuilt binary is replaced below.
	local tsgo_dir="${S}/third_party/typescript/linux-amd64/src/lib"
	found=$("${EPYTHON}" -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' \
		"${tsgo_dir}/../package.json") || die "Failed to read the bundled TypeScript version"
	if [[ "${found}" != "${TSGO_VER}" ]]; then
		die "TypeScript (tsgo) version mismatch: expected ${TSGO_VER}, found ${found}"
	fi

	# And for rollup, whose WebAssembly parser is replaced below (the parser's AST format
	# belongs to one rollup release). chromium-bidi's copy is replaced with WebUI's; a
	# different version there needs re-checking (see below).
	local -A rollup_dirs=(
		["${S}/third_party/node/node_modules/@rollup/wasm-node"]="${ROLLUP_VER}"
		["${S}/third_party/chromium-bidi/node_modules/@rollup/wasm-node"]="${ROLLUP_BIDI_VER}"
		# not rollup, but checked the same way
		["${S}/third_party/devtools-frontend/src/node_modules/typescript"]="${DEVTOOLS_TS_VER}"
	)
	found=$("${EPYTHON}" -c 'import json, sys; d = json.load(open(sys.argv[1]))["dependencies"]
print(d["@polymer/polymer"], d["@webcomponents/shadycss"])' "${S}/third_party/polymer/v3_0/package.json") ||
		die "Failed to read the Polymer version"
	[[ ${found} == "${POLYMER_VER} ${SHADYCSS_VER}" ]] ||
		die "Polymer/ShadyCSS version mismatch: expected ${POLYMER_VER} ${SHADYCSS_VER}, found ${found}"
	local rollup_dir
	for rollup_dir in "${!rollup_dirs[@]}"; do
		found=$("${EPYTHON}" -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' \
			"${rollup_dir}/package.json") || die "Failed to read the version in ${rollup_dir}"
		if [[ "${found}" != "${rollup_dirs[${rollup_dir}]}" ]]; then
			die "Version mismatch in ${rollup_dir}: expected ${rollup_dirs[${rollup_dir}]}, found ${found}"
		fi
	done

	# The tarball's node_modules directories (WebUI, chromium-bidi, DevTools) hold 1329 npm
	# packages, as npm publishes them: mostly generated JavaScript. Delete those the build
	# doesn't use (most of the rest are the ESLint/Stylelint checks, disabled below).
	einfo "Removing unused npm packages ..."
	"${EPYTHON}" "${FILESDIR}/chromium-prune-node-modules.py" "${S}" \
		"${FILESDIR}/chromium-${PV%%.*}-node-modules.txt" || die "Failed to remove unused npm packages"

	# Nothing prebuilt may be used for the build: delete all compiled code (ELF, PE, Mach-O,
	# WebAssembly, LLVM bitcode, SPIR-V, Java/Android bytecode, ...) and all archives, which could
	# hide it (none are build inputs; see files/chromium-binary-audit.py), then provide the few
	# tools the build needs from the system (below), and check the result.
	local binary_allowlist=()
	elog "Removing bundled binaries from source tree ..."
	"${EPYTHON}" "${FILESDIR}/chromium-binary-audit.py" --delete "${binary_allowlist[@]/#/--allow=}" \
		"${S}" > "${T}/binary-removal.log" || die "Failed to remove bundled binaries"
	# Logged (elog), so it is in the messages repeated at the end of emerge: with a kept build tree,
	# nothing else there names the version.
	elog "This is ${CATEGORY}/${PF}."

	# And now we restore any that we actually need, from the host system
	local esbuild_path="${S}/third_party/devtools-frontend/src/third_party/esbuild"
	local -A restore_list=(
		["/usr/bin/esbuild-${ESBUILD_VER}"]="${esbuild_path}/esbuild"
		["/usr/bin/gperf"]="${S}/third_party/gperf/cipd/bin/gperf"
		["/usr/bin/node"]="${S}/third_party/node/linux/node-linux-x64/bin/node"
	)

	for src in "${!restore_list[@]}"; do
		dst="${restore_list[${src}]}"
		if [[ -f "${src}" ]]; then
			einfo "Symlinking ${src} ..."
			# Make sure the parent dir exists; some tarballs don't include (e.g.) node's bindir
			mkdir -p "$(dirname "${dst}")" || die "Failed to create directory for ${dst}"
			# Replace whatever is left there (e.g. a stub or a symlink to /dev/null/INVALID put in
			# place by a user patch or hook instead of the deleted prebuilt binary).
			rm -f "${dst}" || die "Failed to remove ${dst}"
			ln -s "${src}" "${dst}" || die "Failed to symlink ${dst} from ${src}"
			if [[ ! -L "${dst}" || "$(readlink -f "${dst}")" != "${src}" ]]; then
				die "Symlink verification failed for ${dst} -> ${src}"
			fi
		else
			die "Expected to find ${src} to restore ${dst}, but it does not exist."
		fi
	done

	# The native TypeScript compiler must be copied, not symlinked: tsc loads
	# lib*.d.ts from the directory of its symlink-resolved executable, and has
	# to use the in-tree ones next to it (Chromium patches lib.dom.d.ts, see
	# third_party/typescript/README.chromium; and tools/typescript/ts_library.py
	# rejects .d.ts files from outside the source tree).
	local tsgo_src="${BROOT}/usr/lib/typescript/${TSGO_VER}/tsc"
	[[ -f ${tsgo_src} ]] || die "Expected to find ${tsgo_src}, but it does not exist."
	einfo "Copying ${tsgo_src} ..."
	# Remove what is left first: cp would follow a symlink put there instead of the
	# deleted prebuilt binary (e.g. one pointing at /dev/null/INVALID).
	rm -f "${tsgo_dir}/tsc" || die "Failed to remove ${tsgo_dir}/tsc"
	cp "${tsgo_src}" "${tsgo_dir}/tsc" || die "Failed to copy ${tsgo_src}"
	found=$("${tsgo_dir}/tsc" --version) || die "Failed to run ${tsgo_dir}/tsc"
	if [[ "${found}" != "Version ${TSGO_VER}" ]]; then
		die "Unexpected ${tsgo_dir}/tsc --version: ${found}"
	fi

	# Rollup: everything in @rollup/wasm-node's dist/ is generated (the CLI and library
	# bundles, and the WebAssembly parser deleted above). The build only runs dist/bin/rollup;
	# use dev-util/rollup's, built from the same sources (TypeScript, the npm packages its
	# build bundles in, and the parser's Rust). The WebUI bundles are byte-identical.
	rollup_dir="${S}/third_party/node/node_modules/@rollup/wasm-node"
	local rollup_cli="${BROOT}/usr/lib/rollup/${ROLLUP_VER}/rollup"
	[[ -f ${rollup_cli} ]] || die "Expected to find ${rollup_cli}, but it does not exist."
	einfo "Symlinking ${rollup_cli} ..."
	rm -r "${rollup_dir}/dist" || die "Failed to remove ${rollup_dir}/dist"
	mkdir -p "${rollup_dir}/dist/bin" || die
	ln -s "${rollup_cli}" "${rollup_dir}/dist/bin/rollup" || die "Failed to symlink ${rollup_cli}"

	# SwiftShader's copies of libxcb's headers (include/xcb: xcb.h, and xproto.h and shm.h, which
	# libxcb's c_client.py generates from xcbproto) are only used by its X11 surface code (USE=X),
	# which loads libxcb at run time: use the system's, which libxcb's build generates.
	rm -r third_party/swiftshader/include/xcb || die

	# DevTools' TypeScript 6 (only its JavaScript API, lib/typescript.js, is used).
	local devtools_ts="${BROOT}/usr/lib/typescript/${DEVTOOLS_TS_VER}/lib/typescript.js"
	[[ -f ${devtools_ts} ]] || die "Expected to find ${devtools_ts}, but it does not exist."
	einfo "Symlinking ${devtools_ts} ..."
	rm -f "${S}/third_party/devtools-frontend/src/node_modules/typescript/lib/typescript.js" || die
	ln -s "${devtools_ts}" "${S}/third_party/devtools-frontend/src/node_modules/typescript/lib/typescript.js" ||
		die "Failed to symlink ${devtools_ts}"

	# 161's DevTools has a prebuilt Lighthouse bundle for its stand-alone MCP server
	# (front_end/third_party/lighthouse/lighthouse-devtools-mcp-bundle.js), which only for_agents/
	# uses, a group outside the Chromium build (if (!build_with_chromium)): delete it, so that
	# nothing can use it unnoticed (prebuilt JavaScript is a blob).
	rm -f third_party/devtools-frontend/src/front_end/third_party/lighthouse/lighthouse-devtools-mcp-bundle.js ||
		die

	# Other generated files of npm packages (terser's library bundle, chromium-bidi's rollup
	# plugins, ...): dev-util/chromium-node-modules builds them from their sources, as
	# self-contained bundles, at the paths of the files they replace. The packages they include
	# are deleted above (files/chromium-${PV%%.*}-node-modules.txt).
	local cnm_dir="${BROOT}/usr/lib/chromium-node-modules/${PV%%.*}" cnm_pkg cnm_ver cnm_file
	[[ -f ${cnm_dir}/VERSIONS ]] || die "Expected to find ${cnm_dir}/VERSIONS, but it does not exist."
	local cnm_tree="${cnm_dir}/tree"
	while read -r cnm_pkg cnm_ver; do
		# package.json's version, or for a vendored directory without one, README.chromium's
		found=$("${EPYTHON}" -c '
import json, os, re, sys
d = sys.argv[1]
version = None
if os.path.exists(d + "/package.json"):
    version = json.load(open(d + "/package.json")).get("version")
if version is None:
    version = re.search(r"^Version: (\S+)$", open(d + "/README.chromium").read(), re.M).group(1)
print(version)
' "${S}/${cnm_pkg}") || die "Failed to read the version of ${cnm_pkg}"
		[[ ${found} == "${cnm_ver}" ]] ||
			die "Version mismatch in ${cnm_pkg}: dev-util/chromium-node-modules has ${cnm_ver}, found ${found}"
	done < "${cnm_dir}/VERSIONS" || die
	einfo "Replacing generated npm package files with dev-util/chromium-node-modules' ..."
	while IFS= read -r -d '' cnm_file; do
		# Every file replaces one, except new chunks of code-split builds.
		[[ -f ${S}/${cnm_file} || ${cnm_file##*/} == chunk-* ]] ||
			die "${cnm_file} not found in the source tree"
		# Remove first: cp would follow a symlink left in its place.
		rm -f "${S}/${cnm_file}" || die
		cp "${cnm_tree}/${cnm_file}" "${S}/${cnm_file}" || die "Failed to copy ${cnm_file}"
	done < <(cd "${cnm_tree}" && find . -type f -printf '%P\0' || die)
	# DevTools' puppeteer-core (package/lib: the modules DevTools uses, of puppeteer's lib/, and
	# their type declarations). Not api-extractor's rollups of the declarations, which nothing
	# imports (chromium-156-devtools-puppeteer-no-type-rollups.patch).
	local devtools_puppeteer="${S}/third_party/devtools-frontend/src/front_end/third_party/puppeteer/package/lib"
	rm "${devtools_puppeteer}"/{types.d.ts,es5-iife/puppeteer-core-browser.d.ts} || die
	while IFS= read -r -d '' cnm_file; do
		[[ -f ${cnm_dir}/build/devtools-puppeteer/lib/${cnm_file} ]] ||
			die "puppeteer's ${cnm_file} not built by dev-util/chromium-node-modules"
		cp "${cnm_dir}/build/devtools-puppeteer/lib/${cnm_file}" "${devtools_puppeteer}/${cnm_file}" || die
	done < <(cd "${devtools_puppeteer}" && find . \( -name '*.js' -o -name '*.d.ts' \) -printf '%P\0' || die)
	# Chromium patches some npm packages (third_party/node/patches; the tree has them applied).
	# Of the files replaced above, that is only lit-html.js: apply its patch again.
	pushd "${S}/third_party/node" >/dev/null || die
	eapply "${S}/third_party/node/patches/lit_html.patch"
	popd >/dev/null || die

	# chromium-bidi bundles its BiDi mapper (used for browser automation, e.g. chromedriver)
	# with its own copy of rollup ${ROLLUP_BIDI_VER}. Use the one above instead: the mapper
	# then only differs by a little more retained dead code (unused enum entries, pure
	# expressions) and number formatting (-32e3 vs -32000), so one dev-util/rollup suffices.
	local bidi_rollup_dir="${S}/third_party/chromium-bidi/node_modules/@rollup/wasm-node"
	rm -r "${bidi_rollup_dir}" || die "Failed to remove ${bidi_rollup_dir}"
	ln -s ../../../node/node_modules/@rollup/wasm-node "${bidi_rollup_dir}" ||
		die "Failed to symlink ${bidi_rollup_dir}"

	einfo "Checking that no prebuilt binaries are left in the source tree ..."
	binary_allowlist+=(
		# Copied from dev-lang/typescript above
		third_party/typescript/linux-amd64/src/lib/tsc
	)
	"${EPYTHON}" "${FILESDIR}/chromium-binary-audit.py" "${binary_allowlist[@]/#/--allow=}" "${S}" ||
		die "Prebuilt binaries found in the source tree, see above"

	# adjust python interpreter version
	sed -i -e "s|\(^script_executable = \).*|\1\"${EPYTHON}\"|g" .gn || die

	# Use the system copy of hwdata's usb.ids
	sed 's|//third_party/usb_ids/src/usb.ids|/usr/share/hwdata/usb.ids|g' \
		-i services/device/public/cpp/usb/BUILD.gn || die "Failed to set system usb.ids path"

	if use ppc64; then
		pushd third_party/ffmpeg >/dev/null || die
		cp libavcodec/ppc/h264dsp.c libavcodec/ppc/h264dsp_ppc.c || die
		cp libavcodec/ppc/h264qpel.c libavcodec/ppc/h264qpel_ppc.c || die
		popd >/dev/null || die
	fi

	# Interferes with our bundled clang path; we don't want stripped binaries anyway.
	sed -i -e 's|${clang_base_path}/bin/llvm-strip|/bin/true|g' \
		-e 's|${clang_base_path}/bin/llvm-objcopy|/bin/true|g' \
		build/linux/strip_binary.gni || die

	# The checked-in generated files that are regenerated (in src_configure and src_compile): out
	# of the tree, so that only the regenerated ones can be used (see chromium_regenerated_outputs).
	einfo "Moving the checked-in generated files out of the tree ..."
	# With a kept build tree (CHROMIUM_BUILD_DIR), to its upstream-generated/, beside src/ (on the
	# same filesystem: a rename each; the tree may be on another one than ${WORKDIR}).
	if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
		rm -rf "${CHROMIUM_BUILD_TREE:?}/upstream-generated" || die
		mkdir -p "${CHROMIUM_BUILD_TREE}/upstream-generated" || die
		ln -s "${CHROMIUM_BUILD_TREE}/upstream-generated" "${WORKDIR}/upstream-generated" || die
	fi
	chromium_regenerated_outputs | tr ' ' '\n' |
		"${EPYTHON}" -B "${FILESDIR}/chromium-move-generated.py" "${S}" "${WORKDIR}/upstream-generated" \
		"${PORTAGE_BUILDDIR}/.unpacked" "${upstream_patched[@]}" || die "Failed to move the checked-in generated files"
}

# The checked-in generated files the regeneration steps make again (chromium_regenerate_gn,
# chromium_regenerate, chromium_compile), as patterns (see files/chromium-move-generated.py),
# in the order of the steps. src_prepare moves them out of the tree, to
# ${WORKDIR}/upstream-generated, so that the build can only use the regenerated ones; steps that
# keep something of the old files (version stamps, license headers) or need their names read them
# from there. Left in place, each with its reason, are:
# - bootstrap inputs, which their step deletes or overwrites: what ICU's own build (for its
#   generators) compiles and reads, protobuf's C++ code that protoc is built from, FlatBuffers'
#   reflection header that flatc is built from;
# - files kept as they are: version stamps (vpx_version.h, ffversion.h, ...), files edited by
#   hand since (see the steps), and files of which a step regenerates only a part (glic_api.ts'
#   generated block, the values in V8's include/v8-internal.h, nasm's config-mac.h, the target
#   lists in abseil's root BUILD.gn).
# The extension API TypeScript declarations that are regenerated (see chromium_regenerate).
_chromium_ts_definitions() {
	local tsd
	for tsd in tools/typescript/definitions/{chromeos_info_private,command_line_private,i18n}.d.ts \
		tools/typescript/definitions/{metrics_private_individual_apis,networking_private,offscreen,wallpaper}.d.ts \
		chrome/browser/resources/glic/extension/glic_private.d.ts \
		chrome/browser/resources/contextual_tasks/extension/contextual_tasks_private.d.ts; do
		has "${tsd}" "${CHROMIUM_TS_DEFINITIONS_KEPT[@]}" || echo "${tsd}"
	done
}

chromium_regenerated_outputs() {
	# --- chromium_regenerate_gn ---
	# Jinja's identifier pattern
	echo third_party/jinja2/_identifier.py
	# The vendored Rust crates' BUILD.gn files (gnrt)
	echo 'third_party/rust/*/*/BUILD.gn'
	# OpenH264rs' list of sources (159 and later)
	[[ -f third_party/openh264rs/src/tools/gen_sources_gni.rs ]] && echo third_party/openh264rs/src/sources.gni
	# ICU4X's baked data, Linux's (icu4x_datagen)
	[[ -n ${ICU4X_DATAGEN_CLDR_VER} ]] &&
		echo third_party/rust/icu4x_data/{sources.gni,src/lib.rs,src/data/common/}
	# and, since 161, the Temporal IANA normalizer's data (icu4x_datagen's temporal.rs)
	[[ -f tools/crates/icu4x_datagen/src/temporal.rs ]] &&
		echo third_party/rust/icu4x_data/temporal/
	# Dawn's (Tint's) generated BUILD.gn files; src/tint/BUILD.gn is written by hand
	echo 'third_party/dawn/src/tint/*/**/BUILD.gn'
	# abseil's BUILD.gn files (convert_bazel_to_gn.py; of the root BUILD.gn, only two lists)
	echo 'third_party/abseil-cpp/absl/**/BUILD.gn'
	# BoringSSL: gen/ (util/pregenerate) and the tables of its Go and Python generators.
	# crypto/obj/obj_mac.num is objects.go's input (the NIDs) as well as its output: kept.
	local b=third_party/boringssl/src
	echo "${b}/gen/" "${b}/crypto/curve25519/curve25519_tables.h" "${b}/crypto/obj/obj_dat.h" \
		"${b}"/crypto/fipsmodule/ec/{builtin_curves.h,p256-nistz-table.h,p256_table.h} \
		"${b}"/include/openssl/{nid.h,prefix_symbols_internal_c.h,prefix_symbols_internal_S.h}
	# ANGLE's code generators (*autogen*, the Vulkan back-end's shaders), less those not run for
	# Linux (Metal's shaders, dEQP's and Mesa's file lists), and Float16ToFloat32.cpp
	echo 'third_party/angle/**/*autogen*' '!third_party/angle/src/libANGLE/renderer/metal/shaders/**' \
		'!third_party/angle/src/tests/deqp_support/deqp_data_autogen.gni' \
		'!third_party/angle/third_party/mesa/mesa_autogen.gni' \
		third_party/angle/src/libANGLE/renderer/vulkan/shaders/gen/ \
		third_party/angle/doc/ExtensionSupport.md third_party/angle/src/common/Float16ToFloat32.cpp
	# The Khronos headers (chromium-khronos-merge.py keeps their stamps from the old ones)
	local k p h
	for k in ${KHRONOS_HEADERS}; do
		p=( ${k//:/ } )
		for h in ${p[5]//,/ }; do
			[[ ${h} == *=* ]] && echo "${p[4]}/${h#*=}" || echo "${p[4]}/${h#../api/}"
		done
	done
	# Chromium's GPU code
	echo 'gpu/command_buffer/*/*_autogen.*' gpu/GLES2/gl2chromium_autogen.h 'ui/gl/*_autogen*' \
		gpu/vulkan/vulkan_function_pointers.{cc,h} \
		gpu/ipc/common/{generated_vulkan_type_mappings.gni,vulkan_types.mojom,vulkan_types_mojom_traits.cc,vulkan_types_mojom_traits.h}
	# libvpx's configuration and source lists (generate_gni.sh); vpx_version.h is a version stamp
	echo third_party/libvpx/source/config/ '!third_party/libvpx/source/config/vpx_version.h' \
		third_party/libvpx/libvpx_{,test_}srcs.gni

	# --- chromium_regenerate ---
	# ICU's Unicode data files and its data package. Its C/C++ outputs and source/data/in/ are
	# bootstrap inputs of its own build (configure reads data/in/ for its data build's rules), which
	# chromium-icu-regen.sh deletes or overwrites before regenerating them.
	local i=third_party/icu/source/data/unidata
	echo third_party/icu/common/icudtl.dat "${i}/norm2/*.txt" \
		"${i}"/{CaseFolding,confusables,DerivedCoreProperties,DerivedNormalizationProps}.txt \
		"${i}"/{emoji-sequences,emoji-zwj-sequences,NormalizationCorrections,NormalizationTest}.txt \
		"${i}"/{ppucd,SpecialCasing,UnicodeData}.txt
	# Its test data, which the slimmer tarballs of late 2026 (158.0.8127.37, 159.0.8154.6) leave out.
	local t
	for t in third_party/icu/source/test/testdata/{Bidi,GraphemeBreak,LineBreak,SentenceBreak,WordBreak}Test.txt; do
		[[ -e ${t} ]] && echo "${t}"
	done
	# libc++'s <format> tables and <version>
	echo 'third_party/libc++/src/include/__format/*_table.h' \
		third_party/libc++/src/include/version
	# The Vulkan headers
	echo 'third_party/vulkan-headers/src/include/vulkan/vulkan_*.h' third_party/vulkan-headers/src/include/vk_video/
	# FreeType's, OpenJPEG's and libtiff's tables
	echo third_party/freetype/src/src/psnames/pstables.h third_party/pdfium/third_party/freetype/include/pstables.h \
		third_party/pdfium/third_party/libopenjpeg${CHROMIUM_PDFIUM_SRC_SUBDIR:+/${CHROMIUM_PDFIUM_SRC_SUBDIR}}/t1_{,ht_}luts.h \
		third_party/pdfium/third_party/libtiff${CHROMIUM_PDFIUM_SRC_SUBDIR:+/${CHROMIUM_PDFIUM_SRC_SUBDIR}}/tif_fax3sm.c
	# chromium-bidi's protocol types
	echo third_party/chromium-bidi/src/protocol/generated/ third_party/chromium-bidi/src/protocol-parser/generated/
	# Skia's GL interface code, SkSL lexer and SkSL modules
	echo 'third_party/skia/src/gpu/ganesh/gl/*Autogen.cpp' third_party/skia/src/sksl/SkSLLexer.{h,cpp} \
		third_party/skia/src/sksl/generated/
	# V8's keyword table
	echo v8/src/parsing/keywords-gen.h
	# SQLite's amalgamation
	echo third_party/sqlite/src/amalgamation/{sqlite3.c,sqlite3.h,rename_exports.h,shell/shell.c}
	# Wuffs' C library, simdutf's amalgamation, RE2's tables
	echo "third_party/wuffs/src/release/c/wuffs-v${WUFFS_RELEASE_VER%.*}.c" third_party/simdutf/simdutf.{h,cpp} \
		third_party/re2/src/re2/{unicode_groups,unicode_casefold,perl_groups}.cc
	# Bison's and Ragel's output
	echo third_party/blink/renderer/core/xml/xpath_grammar_generated.{cc,h} \
		third_party/emoji-segmenter/$(_chromium_emoji_segmenter_dir)/emoji_presentation_scanner.c
	use !system-harfbuzz &&
		echo third_party/harfbuzz/src/src/hb-{buffer-deserialize-json,buffer-deserialize-text-glyphs}.hh \
			third_party/harfbuzz/src/src/hb-{buffer-deserialize-text-unicode,number-parser}.hh \
			third_party/harfbuzz/src/src/hb-ot-shaper-{indic,khmer,myanmar,use}-machine.hh
	# ipcz's messages, the IME's character composer table, zxcvbn's graphs, libzip's error strings
	echo third_party/ipcz/src/ipcz/{node,test}_messages.{cc,h} ui/base/ime/character_composer_data.h \
		third_party/zxcvbn-cpp/native-src/zxcvbn/adjacency_graphs.{cpp,hpp} third_party/libzip/src/zip_err_str.c
	use wayland && echo third_party/wayland/include/config.h
	# Blink's emoji property table (160 and later)
	[[ -n ${BLINK_EMOJI_UNICODE_VER} ]] && echo third_party/blink/renderer/platform/text/character_emoji_data.h
	# Extension API TypeScript declarations, Glic's API enums
	echo $(_chromium_ts_definitions) chrome/browser/resources/glic/glic_api/glic_api_generated.ts
	if use !system-harfbuzz; then
		echo third_party/harfbuzz/src/src/hb-ot-shaper-{arabic-joining-list,arabic-pua,arabic-table,use-table}.hh \
			third_party/harfbuzz/src/src/hb-{ucd-table,unicode-emoji-table}.hh \
			third_party/harfbuzz/src/src/hb-ot-shaper-{indic-table,vowel-constraints}.cc
	fi
	use !prebuilt-chromedriver-atoms && echo "$(_chromium_selenium_atoms_dir)"/atoms.{h,cc}
	# nasm's tables (its PERLREQ_CLEANABLE), configure output and zlib's tables; config/config.h is
	# Chromium's own, config/config-mac.h only edited
	local n=third_party/nasm
	echo "${n}"/x86/{insnsb.c,insnsa.c,insnsd.c,insnsi.h,insnsn.c,regs.c,regs.h,regflags.c,regdis.c,regdis.h} \
		"${n}"/x86/{regvals.c,iflag.c,iflaggen.h} "${n}"/asm/{tokhash.c,tokens.h,pptok.h,pptok.c,directbl.c} \
		"${n}"/asm/{directiv.h,warnings_c.h} "${n}"/{macros/macros.c,include/warnings.h,version.h} \
		"${n}"/config/{config-linux.h,unconfig.h} "${n}"/zlib/{crc32.h,inffixed.h}
	# The SPIR-V headers (makeExtinstHeaders.py and buildHeaders' outputs; the grammars are inputs)
	local s
	for s in third_party/spirv-headers/src third_party/swiftshader/third_party/SPIRV-Headers; do
		s+=/include/spirv/unified1
		echo "${s}"/{AMD_gcn_shader,AMD_shader_ballot,AMD_shader_explicit_vertex_parameter,AMD_shader_trinary_minmax}.h \
			"${s}"/{DebugInfo,NonSemanticClspvReflection,NonSemanticDebugBreak,NonSemanticDebugPrintf}.h \
			"${s}"/{NonSemanticVkspReflection,OpenCLDebugInfo100,TOSA.001000.1}.h \
			"${s}"/spirv.{bf,cs,h,hpp,hpp11,json,lua,py} "${s}/spv.d"
	done
	s=third_party/spirv-headers/src/include/spirv/unified1
	echo "${s}"/{ArmExperimentalMLOperations,ArmMotionEngine.100,NonSemanticGraphDebugInfo}.h \
		"${s}/org/khronos/spv/Spv.java"
	# SwiftShader's Vulkan headers; vulkan_profiles.hpp is Vulkan-Profiles' (and not used)
	local w=third_party/swiftshader/include
	echo "${w}/vulkan/vulkan_*.h" "${w}/vk_video/" "${w}/vulkan/*.hpp" "${w}/vulkan/*.cppm" \
		"!${w}/vulkan/vulkan_profiles.hpp"
	use amd64 && echo third_party/swiftshader/third_party/llvm-subzero/build/Linux/include/llvm/{IR/Attributes.gen,IR/Intrinsics.gen,Support/DataTypes.h}
	# net's root certificate list, libutf's rune tables (mkrunetype.awk's; isalpharune.c was edited
	# by hand since), tools/metrics' setup_modules.py shims
	echo net/cert/root_cert_list_generated.h \
		third_party/utf/src/runetype/is{cntrl,digit,lower,space,title,upper}rune.c 'tools/metrics/**/setup_modules.py'
	# The Vulkan loader's and Vulkan-Utility-Libraries' generated sources
	local v=third_party/vulkan-utility-libraries/src
	echo third_party/vulkan-loader/src/loader/generated/ third_party/vulkan-loader/src/tests/framework/generated/ \
		third_party/vulkan-loader/src/tests/framework/layer/generated/ \
		"${v}"/include/vulkan/utility/{vk_dispatch_table.h,vk_format_utils.h,vk_safe_struct.hpp,vk_struct_helper.hpp} \
		"${v}/include/vulkan/vk_enum_string_helper.h" "${v}"/src/vulkan/vk_safe_struct_{core,ext,khr,utils,vendor}.cpp
	# OpenXR's headers and loader dispatch code
	local o=third_party/openxr/src
	echo "${o}"/include/openxr/openxr{,_platform,_loader_negotiation,_reflection,_reflection_structs,_reflection_parent_structs}.h \
		"${o}"/src/xr_generated_dispatch_table{,_core}.{c,h} "${o}"/src/loader/xr_generated_loader.{cpp,hpp}
	# DevTools' generated files, and its JavaScript bundles (lit's, codemirror.next's,
	# web-vitals', third-party-web's) and ClientVariations.js
	local d=third_party/devtools-frontend/src
	echo "${d}/front_end/models/javascript_metadata/NativeFunctions.ts"
	# Up to 159 (160's DevTools build generates it itself)
	[[ -e ${d}/front_end/generated/SupportedCSSProperties.ts ]] &&
		echo "${d}/front_end/generated/SupportedCSSProperties.ts"
	# Up to 158 (159's DevTools build generates these itself)
	[[ -e ${d}/front_end/generated/InspectorBackendCommands.ts ]] &&
		echo "${d}"/front_end/generated/{ARIAProperties,Deprecation,InspectorBackendCommands,protocol}.ts \
			"${d}"/front_end/generated/protocol-{mapping,proxy-api}.d.ts \
			"${d}/third_party/blink/public/devtools_protocol/browser_protocol.json"
	# XNNPACK's micro-kernels and build_identifier.c
	echo 'third_party/xnnpack/src/src/**/gen/' third_party/xnnpack/build_identifier.c
	# Polymer's bundle
	echo third_party/polymer/v3_0/components-chromium/polymer/polymer_bundled.min.js
	echo "${d}/front_end/third_party/lit/lib/*.js" "${d}/front_end/third_party/lit/lib/*.js.map" \
		"${d}"/front_end/third_party/codemirror.next/codemirror.next.js{,.map} \
		"${d}/front_end/third_party/codemirror.next/chunk/*.js" "${d}/front_end/third_party/codemirror.next/chunk/*.js.map" \
		"${d}/front_end/third_party/web-vitals/package/dist/modules/" \
		"${d}/front_end/third_party/third-party-web/lib/nostats-subset.js" \
		components/variations/proto/devtools/client_variations.js \
		"${d}/front_end/third_party/chromium/client-variations/ClientVariations.js"
	# FFmpeg's, libaom's and dav1d's configuration for this build (version stamps kept)
	local ffmpeg_arch aom_cfg dav1d_arch
	case ${ARCH} in
		amd64) ffmpeg_arch=x64 aom_cfg=x64 dav1d_arch=x64 ;;
		arm64) ffmpeg_arch=arm64 aom_cfg=arm64-cpu-detect dav1d_arch=arm64 ;;
	esac
	if [[ -n ${ffmpeg_arch} ]]; then
		local f=third_party/ffmpeg/chromium/config/$( (use bindist || use proprietary-codecs) && echo Chrome || echo Chromium)
		echo "${f}/linux/${ffmpeg_arch}/" "!${f}/linux/${ffmpeg_arch}/libavutil/ffversion.h"
		echo "third_party/libaom/source/config/linux/${aom_cfg}/config/" "third_party/dav1d/config/linux/${dav1d_arch}/"
	fi
	echo third_party/libaom/source/libaom/av1/common/wedge_masks_data.inc

	# --- chromium_compile ---
	# protobuf's Python modules (its C++ code is protoc's bootstrap)
	echo third_party/protobuf/python/google/protobuf/{descriptor_pb2.py,compiler/plugin_pb2.py,internal/python_edition_defaults.py}
	# net's effective_tld_names.gperf (161 makes it in the build instead)
	_chromium_tld_gperf_checked_in && echo net/base/registry_controlled_domains/effective_tld_names.gperf
	# TensorFlow Lite's and LiteRT's FlatBuffers headers (FlatBuffers' reflection header is flatc's
	# bootstrap) and builtin op lists
	echo third_party/tflite/src/tensorflow/compiler/mlir/lite/schema/{schema,conversion_metadata}_generated.h \
		third_party/tflite/src/tensorflow/lite/acceleration/configuration/configuration_generated.h \
		third_party/litert/src/tflite/converter/schema/schema_generated.h \
		third_party/tflite/src/tensorflow/lite/{builtin_ops.h,kernels/builtin_ops_list.inc} \
		third_party/litert/src/tflite/{builtin_ops.h,kernels/builtin_ops_list.inc}
	# V8's static roots
	# (V8 moved its checked-in generated files to src/gen/ in 158)
	if [[ -d v8/src/gen/intl-wasm ]]; then
		echo v8/src/gen/intl-wasm/static-roots.h
	else
		echo v8/src/roots/static-roots-intl-wasm.h
	fi
	# The top domains' skeletons
	echo 'components/url_formatter/spoof_checks/top_domains/*.skeletons'
}

# Regeneration of the files GN reads (BUILD.gn and .gni files, and the generated sources they
# list): run from chromium_configure before gn gen. See chromium_regenerate for the others.
# Some generators write the copyright year of the file they replace, or else the current year:
# give the regenerated files under the given directories the year of their checked-in copies
# (in ${WORKDIR}/upstream-generated), so that the output doesn't depend on the build date.
chromium_keep_copyright_years() {
	local f old year
	while IFS= read -r -d '' f; do
		old="${WORKDIR}/upstream-generated/${f}"
		[[ -f ${old} ]] || continue
		year=$(sed -n -E '1,5{s/.*Copyright ([0-9]{4}).*/\1/p}' "${old}") || die
		year=${year%%$'\n'*}
		[[ -n ${year} ]] || continue
		sed -i -E "1,5s/Copyright [0-9]{4}/Copyright ${year}/" "${f}" || die
	done < <(find "$@" -name BUILD.gn -print0)
}

# chromium_regen_steps JOB...: run regeneration steps, the functions chromium_regen_<step>, as
# parallel jobs (at most makeopts_jobs at a time; CHROMIUM_REGEN_JOBS overrides it, 1 runs them one
# after another). A job is a step, or steps joined with "+" that run in that order. Each job runs
# in a subshell (its own working directory and variables) with its output in ${T}/regen/<job>.log,
# shown afterwards in the order given; the steps write different files. Dies after all are done if
# one failed.
chromium_regen_steps() {
	local max=${CHROMIUM_REGEN_JOBS:-$(makeopts_jobs)} logs="${T}/regen" job failed=()
	mkdir -p "${logs}" || die
	for job; do
		rm -f "${logs}/${job}.ok" || die
		while (( $(jobs -rp | wc -l) >= max )); do
			wait -n
		done
		(
			# A failure ends this job, not the phase: it is reported below.
			die() { eerror "${*:-(no error message)}"; exit 1; }
			local step
			for step in ${job//+/ }; do
				"chromium_regen_${step}" || exit 1
			done
			touch "${logs}/${job}.ok"
		) > "${logs}/${job}.log" 2>&1 &
	done
	wait
	for job; do
		cat "${logs}/${job}.log" || die
		[[ -e ${logs}/${job}.ok ]] || failed+=( "${job}" )
	done
	[[ -z ${failed[*]} ]] || die "Regeneration failed: ${failed[*]} (see ${logs}/)"
}

chromium_regen_jinja() {
	# First, as other generators use Chromium's jinja2 (which imports it): Jinja's identifier
	# pattern (third_party/jinja2/_identifier.py, the characters Python accepts in
	# identifiers beyond \w) is written by its scripts/generate_identifier_pattern.py: regenerate
	# it. It follows the Unicode version of the Python running it, so it is newer than the
	# checked-in one (only non-ASCII template identifiers, which Chromium's templates don't use,
	# are affected).
	einfo "Regenerating Jinja's identifier pattern ..."
	mkdir -p "${WORKDIR}/jinja/scripts" "${WORKDIR}/jinja/src/jinja2" || die
	cp "${DISTDIR}/jinja-${JINJA_COMMIT:0:10}-generate_identifier_pattern.py" \
		"${WORKDIR}/jinja/scripts/generate_identifier_pattern.py" || die
	"${EPYTHON}" -B "${WORKDIR}/jinja/scripts/generate_identifier_pattern.py" &&
		cp "${WORKDIR}/jinja/src/jinja2/_identifier.py" third_party/jinja2/_identifier.py ||
		die "Failed to regenerate Jinja's _identifier.py"
}

chromium_regen_rust_gn() {
	# The BUILD.gn files of the vendored Rust crates (third_party/rust/<crate>/<epoch>/) are
	# gnrt's output, from the crates' Cargo metadata and gnrt_config.toml: regenerate them with
	# dev-util/gnrt. It runs `cargo metadata` offline on the vendored crates, with a nightly
	# flag (Chromium's cargo is a beta), and `gn format`.
	einfo "Regenerating the vendored Rust crates' BUILD.gn files ..."
	RUSTC_BOOTSTRAP=1 CARGO_HOME="${T}/gnrt-cargo-home" "${BROOT}/usr/lib/gnrt/${CHROMIUM_GNRT_SLOT:-${PV%%.*}}/gnrt" gen \
		> "${T}/gnrt.log" 2>&1 || die "gnrt gen failed (see ${T}/gnrt.log)"
}

chromium_regen_icu4x_data() {
	# ICU4X's baked data for Chromium (third_party/rust/icu4x_data: src/lib.rs, sources.gni and
	# src/data/<platform>/ for each of Chromium's ICU data platforms; Linux's is common) is the
	# output of Chromium's tools/crates/icu4x_datagen, from CLDR's JSON, ICU's export data,
	# Unicode's character data, the tzdb and the segmenter's LSTM models (ICU4X_DATAGEN_*),
	# filtered by third_party/icu/filters/ and patched with third_party/rust/icu4x_data/patches/.
	# Regenerate common's with dev-util/chromium-icu4x-datagen (sources.gni is a GN input: before
	# gn gen). It formats mod.rs with third_party/rust-toolchain/bin/rustfmt when there is one,
	# and checks that sources.gni exists before it rewrites it.
	einfo "Regenerating ICU4X's baked data ..."
	local d="${WORKDIR}/icu4x-sources"
	mkdir -p "${d}"/unicode/{ucd,emoji} "${d}/tzdb" || die
	cp "${DISTDIR}/unicode-data-${ICU4X_DATAGEN_UNICODE_VER}-UCD.zip" "${d}/unicode/ucd/UCD.zip" || die
	cp "${DISTDIR}/unicode-${ICU4X_DATAGEN_UNICODE_VER}-emoji-sequences.txt" \
		"${d}/unicode/emoji/emoji-sequences.txt" || die
	tar -xzf "${DISTDIR}/tzdata${ICU4X_DATAGEN_TZDB_VER}.tar.gz" -C "${d}/tzdb" || die
	touch third_party/rust/icu4x_data/sources.gni || die
	# 161 and later (icu4x_datagen's temporal.rs) also bakes the Temporal IANA normalizer from the
	# tzdb (ICU4X_TZDB_DIR, which must be the TZVersion of third_party/icu/source/data/misc/
	# zoneinfo64.txt: ICU4X_DATAGEN_TZDB_VER), and formats it itself with
	# third_party/rust-toolchain/bin/rustfmt, in two steps the tree's rustfmt could not redo
	# afterwards. Without that bundled toolchain, provide the selected Rust's rustfmt there for the
	# run.
	local tmp_rustfmt=
	if [[ -f tools/crates/icu4x_datagen/src/temporal.rs && ! -e third_party/rust-toolchain/bin/rustfmt ]]; then
		local rustfmt="${BROOT}/usr/bin/rustfmt-$([[ ${RUST_TYPE} == binary ]] && echo bin-)${RUST_SLOT}"
		[[ -x ${rustfmt} ]] || die "${rustfmt} not found"
		mkdir -p third_party/rust-toolchain/bin || die
		ln -s "${rustfmt}" third_party/rust-toolchain/bin/rustfmt || die
		tmp_rustfmt=1
	fi
	ICU4X_CLDR_DIR="${DISTDIR}/cldr-${ICU4X_DATAGEN_CLDR_VER}-json-full.zip" \
		ICU4X_ICUEXPORT_DIR="${DISTDIR}/icu4x-icuexportdata-${ICU4X_DATAGEN_ICUEXPORT_VER}.zip" \
		ICU4X_UNICODE_DIR="${d}/unicode" ICU4X_TZDB_DIR="${d}/tzdb" \
		ICU4X_SEGMENTER_LSTM_DIR="${DISTDIR}/lstm_word_segmentation-${ICU4X_DATAGEN_LSTM_VER}-models.zip" \
		"${BROOT}/usr/lib/chromium-icu4x-datagen/${CHROMIUM_ICU4X_DATAGEN_SLOT:-${PV%%.*}}/icu4x_datagen" generate --platforms common \
		> "${T}/icu4x_datagen.log" 2>&1 || die "icu4x_datagen failed (see ${T}/icu4x_datagen.log)"
	if [[ -n ${tmp_rustfmt} ]]; then
		rm third_party/rust-toolchain/bin/rustfmt || die
		rmdir --ignore-fail-on-non-empty third_party/rust-toolchain/bin third_party/rust-toolchain || die
	fi
	if [[ ! -e third_party/rust-toolchain/bin/rustfmt ]]; then
		# As icu4x_datagen formats them (its mod.rs starts with @generated, which rustfmt skips
		# in a file but not on stdin).
		# The selected Rust's rustfmt, as src_prepare points bindgen to it.
		local rustfmt="${BROOT}/usr/bin/rustfmt-$([[ ${RUST_TYPE} == binary ]] && echo bin-)${RUST_SLOT}" f
		[[ -x ${rustfmt} ]] || die "${rustfmt} not found"
		"${rustfmt}" --config-path=.rustfmt.toml third_party/rust/icu4x_data/src/lib.rs || die
		f=third_party/rust/icu4x_data/src/data/common/mod.rs
		"${rustfmt}" --config-path=.rustfmt.toml --emit=stdout < "${f}" > "${f}.fmt" && mv "${f}.fmt" "${f}" ||
			die "Failed to format ${f}"
	fi
}

chromium_regen_openh264rs_gn() {
	# OpenH264rs' sources.gni (159 and later; a GN input: before gn gen) is the output of its
	# tools/gen_sources_gni.rs (`cargo run --bin gen_sources_gni`), which only uses std and
	# CARGO_MANIFEST_DIR: build it with rustc and run it.
	local d=third_party/openh264rs/src
	[[ -f ${d}/tools/gen_sources_gni.rs ]] || return 0
	einfo "Regenerating OpenH264rs' sources.gni ..."
	CARGO_MANIFEST_DIR="${S}/${d}" rustc --edition=2024 -O "${d}/tools/gen_sources_gni.rs" \
		-o "${T}/gen_sources_gni" && "${T}/gen_sources_gni" ||
		die "Failed to regenerate OpenH264rs' sources.gni"
}

chromium_regen_dawn_gn() {
	# Dawn's and Tint's BUILD.gn files are generated by its tools/src/cmd/gen, from templates and
	# Tint's sources: regenerate them (Go, offline: a go.mod with just the modules the tool
	# imports, from SRC_URI). Existing files keep their copyright year.
	einfo "Regenerating Dawn's generated BUILD.gn files ..."
	local dawn_go="${WORKDIR}/dawn-go" dawn_m dawn_mod dawn_ver f
	mkdir -p "${dawn_go}/proxy" third_party/dawn/buildtools/linux64 || die
	printf 'module dawn.googlesource.com/dawn\n\ngo 1.25\n\nrequire (\n' > "${dawn_go}/go.mod" || die
	for dawn_m in ${DAWN_GO_MODULES}; do
		dawn_mod=${dawn_m%@*} dawn_ver=${dawn_m#*@}
		mkdir -p "${dawn_go}/proxy/${dawn_mod}/@v" || die
		for f in mod zip; do
			cp "${DISTDIR}/gomod-${dawn_mod//\//-}@${dawn_ver}.${f}" \
				"${dawn_go}/proxy/${dawn_mod}/@v/${dawn_ver}.${f}" || die
		done
		printf '{"Version":"%s"}\n' "${dawn_ver}" > "${dawn_go}/proxy/${dawn_mod}/@v/${dawn_ver}.info" || die
		echo "${dawn_ver}" > "${dawn_go}/proxy/${dawn_mod}/@v/list" || die
		printf '\t%s %s\n' "${dawn_mod}" "${dawn_ver}" >> "${dawn_go}/go.mod" || die
		grep "^${dawn_mod} ${dawn_ver}[ /]" third_party/dawn/go.sum >> "${dawn_go}/go.sum" ||
			die "${dawn_m} is not in Dawn's go.sum"
	done
	echo ')' >> "${dawn_go}/go.mod" || die
	# The generator formats its output with buildtools/linux64/gn.
	ln -s "$(type -P gn)" third_party/dawn/buildtools/linux64/gn || die
	pushd third_party/dawn >/dev/null || die
	GOFLAGS="-mod=mod -modcacherw" GOPROXY="file://${dawn_go}/proxy" GOSUMDB=off GOTOOLCHAIN=local \
		GOCACHE="${dawn_go}/cache" GOPATH="${dawn_go}/path" CGO_ENABLED=0 \
		go run -modfile="${dawn_go}/go.mod" ./tools/src/cmd/gen build > "${T}/dawn-gen.log" 2>&1 ||
		die "Dawn's gen failed (see ${T}/dawn-gen.log)"
	popd >/dev/null || die
	chromium_keep_copyright_years third_party/dawn
	rm -r third_party/dawn/buildtools || die
}

chromium_regen_abseil_gn() {
	# abseil's BUILD.gn files are generated from its BUILD.bazel files by Chromium's
	# convert_bazel_to_gn.py (no Bazel needed: it parses them as Python). Its main() insists on a
	# checkout named src/, so call convert_all() itself. Existing files keep their copyright year.
	einfo "Regenerating abseil's generated BUILD.gn files ..."
	"${EPYTHON}" -B -c 'import sys; sys.path.insert(0, sys.argv[1]); import convert_bazel_to_gn as c; c.convert_all(sys.argv[1])' \
		"${S}/third_party/abseil-cpp" > "${T}/abseil-gn.log" 2>&1 ||
		die "Failed to regenerate abseil's BUILD.gn files (see ${T}/abseil-gn.log)"
	chromium_keep_copyright_years third_party/abseil-cpp
}

chromium_regen_boringssl() {
	# BoringSSL checks in generated files: gen/ (the assembly from its perlasm scripts, the
	# error-string table and the source lists GN reads), written by util/pregenerate, and the
	# tables written by crypto/fipsmodule/ec/make_tables.go (P-256, built-in curves),
	# crypto/obj/objects.go (OIDs, nid.h) and crypto/curve25519/make_curve25519_tables.py.
	# Regenerate them with those generators (Go, offline: a go.mod without the dependencies of
	# BoringSSL's other tools). Not regenerated, treated as source: third_party/fiat/ (Fiat
	# Cryptography's output, see README.md), and crypto/hrss/asm/poly_rq_mul.S, output of the
	# HRSS authors' poly_rq_mul.py but edited by hand in BoringSSL since (2018-2025).
	einfo "Regenerating BoringSSL's generated files ..."
	local bssl="${S}/third_party/boringssl/src" bssl_bin="${T}/boringssl-bin"
	mkdir -p "${bssl_bin}" || die
	if use bundled-toolchain; then
		# No system clang-format: the generators pipe their output through it, so pass it on
		# unformatted (only the layout differs).
		printf '#!/bin/sh\nexec cat\n' > "${bssl_bin}/clang-format" || die
		chmod +x "${bssl_bin}/clang-format" || die
	else
		ln -s "$(get_llvm_prefix -b)/bin/clang-format" "${bssl_bin}/clang-format" || die
	fi
	printf 'module boringssl.googlesource.com/boringssl.git\n\ngo 1.24\n' > "${T}/boringssl-go.mod" || die
	local bssl_env=( PATH="${bssl_bin}:${PATH}" GOFLAGS=-mod=mod GOPROXY=off GOTOOLCHAIN=local
		GOCACHE="${T}/go-cache" GOPATH="${T}/go" CGO_ENABLED=0 PYTHONDONTWRITEBYTECODE=1 )
	pushd "${bssl}" >/dev/null || die
	env "${bssl_env[@]}" go build -modfile="${T}/boringssl-go.mod" -o "${T}/boringssl-pregenerate" \
		./util/pregenerate || die "Failed to build BoringSSL's pregenerate"
	# -clang= skips the symbol lists for Windows (gen/boringssl_prefix_symbols_*), unused here.
	env "${bssl_env[@]}" "${T}/boringssl-pregenerate" -perl "$(type -P perl)" -clang= ||
		die "Failed to regenerate BoringSSL's gen/"
	cd crypto/fipsmodule/ec || die
	env "${bssl_env[@]}" go run -modfile="${T}/boringssl-go.mod" make_tables.go ||
		die "Failed to regenerate BoringSSL's EC tables"
	cd ../../obj || die
	env "${bssl_env[@]}" go run -modfile="${T}/boringssl-go.mod" objects.go ||
		die "Failed to regenerate BoringSSL's OID tables"
	cd ../curve25519 || die
	env "${bssl_env[@]}" "${EPYTHON}" make_curve25519_tables.py > curve25519_tables.h.new ||
		die "Failed to regenerate BoringSSL's curve25519 tables"
	mv curve25519_tables.h{.new,} || die
	popd >/dev/null || die
}

chromium_regen_angle() {
	# ANGLE checks in the output of its ~30 code generators (entry points, format tables,
	# shader lexers/parsers and symbol tables, its Vulkan back-end's compiled shaders); run
	# them instead (see the script), with the inputs from SRC_URI and the system's glslang
	# validator.
	local angle_xml="${WORKDIR}/angle-xml" f
	mkdir -p "${angle_xml}" || die
	for f in OpenGL-Registry-${ANGLE_GL_REGISTRY_COMMIT:0:8}-{gl,glx,wgl}.xml \
		EGL-Registry-${ANGLE_EGL_REGISTRY_COMMIT:0:8}-egl.xml OpenCL-Docs-${ANGLE_CL_DOCS_COMMIT:0:8}-cl.xml \
		Vulkan-Headers-${VULKAN_HEADERS_COMMIT:0:8}-vk.xml; do
		cp "${DISTDIR}/${f}" "${angle_xml}/${f##*-}" || die
	done
	einfo "Regenerating ANGLE's generated code ..."
	"${EPYTHON}" -B "${FILESDIR}/chromium-angle-regen.py" "${S}" "${angle_xml}" \
		"${WORKDIR}/perfect-hash-${ANGLE_PERFECT_HASH_VER}" "${BROOT}/usr/bin/glslangValidator" \
		"$(type -P flex)" "$(type -P bison)" \
		"$(usex bundled-toolchain '' "$(get_llvm_prefix -b)/bin/clang-format")" "$(type -P gn)" ||
		die "Failed to regenerate ANGLE's generated code"

	# src/common/Float16ToFloat32.cpp is the output of the Float16ToFloat32.py next to it (not one
	# of run_code_generation.py's generators), formatted with ANGLE's clang-format style.
	( cd third_party/angle/src/common && "${EPYTHON}" -B Float16ToFloat32.py ) > "${T}/Float16ToFloat32.cpp" ||
		die "Failed to regenerate ANGLE's Float16ToFloat32.cpp"
	if use !bundled-toolchain; then
		"$(get_llvm_prefix -b)/bin/clang-format" -i --style=file:third_party/angle/.clang-format \
			"${T}/Float16ToFloat32.cpp" || die
	fi
	mv "${T}/Float16ToFloat32.cpp" third_party/angle/src/common/Float16ToFloat32.cpp || die
}

chromium_regen_khronos() {
	# The Khronos headers in third_party/khronos and ANGLE's include/ are copies of Khronos'
	# generated headers. They are regenerated from the registry they were made from, with its
	# genheaders.py (KHRONOS_HEADERS), and installed with files/chromium-khronos-merge.py: the
	# generation date and registry commit stamps are kept (version stamps), and so are ANGLE's
	# includes of its own extension headers; third_party/khronos' differ only in old comments. Kept
	# as source: those Chromium modified (third_party/khronos: GLES2/gl2.h, gl2ext.h, EGL/eglext.h;
	# README.chromium) and ANGLE's GLES1 headers (GLES/gl.h, glext.h), which ANGLE edited. Before the
	# GPU code: ui/gl/generate_bindings.py reads them.
	einfo "Regenerating the Khronos GL and EGL headers ..."
	local khr khr_p khr_h khr_w khr_f
	for khr in ${KHRONOS_HEADERS}; do
		khr_p=( ${khr//:/ } )
		khr_w="${WORKDIR}/khronos-${khr_p[0]}-${khr_p[1]:0:10}"
		mkdir -p "${khr_w}/${khr_p[2]}" || die
		for khr_f in genheaders.py reg.py "${khr_p[3]}"; do
			cp "${DISTDIR}/${khr_p[0]}-${khr_p[1]:0:10}-${khr_f}" "${khr_w}/${khr_p[2]}/${khr_f}" || die
		done
		for khr_h in ${khr_p[5]//,/ }; do
			local khr_dest="${khr_p[4]}/${khr_h#*=}"
			[[ ${khr_h} == *=* ]] || khr_dest="${khr_p[4]}/${khr_h#../api/}"
			khr_h=${khr_h%%=*}
			local khr_out="${khr_w}/${khr_p[2]}/${khr_h}"
			mkdir -p "${khr_out%/*}" || die
			( cd "${khr_w}/${khr_p[2]}" && "${EPYTHON}" -B "${FILESDIR}/chromium-khronos-genheaders.py" \
				genheaders.py -registry "${khr_p[3]}" "${khr_h}" ) >> "${T}/khronos-headers.log" 2>&1 ||
				die "genheaders.py ${khr_h} failed"
			[[ -f ${khr_out} ]] || die "genheaders.py did not write ${khr_h} (see ${T}/khronos-headers.log)"
			"${EPYTHON}" -B "${FILESDIR}/chromium-khronos-merge.py" "${khr_out}" "${khr_dest}" "${ug}/${khr_dest}" ||
				die "Failed to install ${khr_dest}"
		done
	done
}

chromium_regen_gpu_code() {
	# Chromium's own checked-in generated GPU code: the command buffer's GLES2/raster/WebGPU
	# client and service code, the GL and Vulkan function bindings (Vulkan's from vk.xml, put
	# in place above) and Vulkan's mojo types (with their type mappings, a .gni file GN reads).
	# The generators insist on a checkout named src/ or chromium/ (S is src/), and format their output with
	# third_party/depot_tools/clang-format (a wrapper that runs a prebuilt one; replaced while
	# they run, and they ignore its failures).
	einfo "Regenerating Chromium's generated GPU code ..."
	mv third_party/depot_tools/clang-format{,.orig} || die
	if use bundled-toolchain; then
		# No system clang-format: leave the output unformatted (only the layout differs).
		printf '#!/bin/sh\nexit 0\n' > third_party/depot_tools/clang-format || die
		chmod +x third_party/depot_tools/clang-format || die
	else
		ln -s "$(get_llvm_prefix -b)/bin/clang-format" third_party/depot_tools/clang-format || die
	fi
	local gpu_gen
	for gpu_gen in gpu/command_buffer/build_{gles2,raster,webgpu}_cmd_buffer.py ui/gl/generate_bindings.py \
		gpu/vulkan/generate_bindings.py gpu/ipc/common/generate_vulkan_types.py; do
		( PATH="${S}/third_party/depot_tools:${PATH}" "${EPYTHON}" -B "${S}/${gpu_gen}" ) \
			> "${T}/$(basename ${gpu_gen} .py).log" 2>&1 ||
			die "${gpu_gen} failed (see ${T}/$(basename ${gpu_gen} .py).log)"
	done
	rm third_party/depot_tools/clang-format || die
	mv third_party/depot_tools/clang-format{.orig,} || die
}

chromium_regen_libvpx() {
	# libvpx's configuration (source/config/: vpx_config.*, the *_rtcd.h headers) is the output of
	# its configure and rtcd.pl, as Chromium's generate_gni.sh runs them (for all platforms):
	# regenerate it. ppc64 needs it anyway, upstream doesn't ship one. It has to be done before
	# unbundling. vpx_version.h is a version stamp (git describe), kept.
	pushd third_party/libvpx >/dev/null || die
	use ppc64 && { mkdir -p source/config/linux/ppc64 || die ; }
	cp source/config/vpx_version.h "${T}/vpx_version.h" || die
	# requires git and clang, bug #832803
	# Revert https://chromium.googlesource.com/chromium/src/+/b463d0f40b08b4e896e7f458d89ae58ce2a27165%5E%21/third_party/libvpx/generate_gni.sh
	# and https://chromium.googlesource.com/chromium/src/+/71ebcbce867dd31da5f8b405a28fcb0de0657d91%5E%21/third_party/libvpx/generate_gni.sh
	# since we're not in a git repo
	sed -i -e "s|^update_readme||g; s|clang-format|${EPREFIX}/bin/true|g; /^git -C/d; /git cl/d; /cd \$BASE_DIR\/\$LIBVPX_SRC_DIR/ign format --in-place \$BASE_DIR\/BUILD.gn\ngn format --in-place \$BASE_DIR\/libvpx_srcs.gni" \
		generate_gni.sh || die
	einfo "Regenerating libvpx's configuration ..."
	( chromium_target_env && ./generate_gni.sh ) > "${T}/libvpx-generate_gni.log" 2>&1 ||
		die "generate_gni.sh failed (see ${T}/libvpx-generate_gni.log)"
	cp "${T}/vpx_version.h" source/config/vpx_version.h || die
	popd >/dev/null || die
}

chromium_regenerate_gn() {
	# The compilers and flags of the build tools and configure runs (see chromium_regen_env).
	local -x CC=${CC} CXX=${CXX} CFLAGS=${CFLAGS} CXXFLAGS=${CXXFLAGS} CPPFLAGS=${CPPFLAGS} \
		LDFLAGS=${LDFLAGS} FFLAGS=${FFLAGS} FCFLAGS=${FCFLAGS}
	local chromium_target_vars
	chromium_regen_env
	# The checked-in generated files (see chromium_regenerated_outputs)
	local ug="${WORKDIR}/upstream-generated"

	# Jinja first (the others use Chromium's jinja2), the Khronos headers before the GPU code (which
	# reads them); the rest in parallel (see chromium_regen_steps).
	chromium_regen_steps jinja
	chromium_regen_steps angle libvpx boringssl khronos+gpu_code dawn_gn rust_gn abseil_gn openh264rs_gn \
		${ICU4X_DATAGEN_CLDR_VER:+icu4x_data}
}

# Regeneration of the other generated files, with their generators: run from chromium_compile
# before anything is built with ninja, then the unbundling (which deletes some of their inputs).
chromium_regen_icu() {
	# Chromium's bundled ICU checks in generated files: its preprocessed Unicode data, the
	# property, normalization and collation data built from it (C headers and binary inputs of
	# its data package), rule parser tables, urename.h and the data package itself, icudtl.dat.
	# Regenerate them (files/chromium-icu-regen.sh) from Unicode's release files and ICU's own
	# sources and tools, with the generators ICU's release leaves out (SRC_URI). Kept as they
	# are, as Unicode's published release data: the locale data ICU converts from CLDR with its
	# Java tools (source/data/*/*.txt, FractionalUCA.txt, UCARules.txt, localefallback_data.h).
	einfo "Regenerating ICU's generated files ..."
	local icu_unicode="${WORKDIR}/icu-unicode" icu_tools="${WORKDIR}/icu-tools" icu_f
	mkdir -p "${icu_unicode}"/{ucd,idna,security,emoji} "${icu_tools}"/{py,c/genprops,c/genuca} \
		"${WORKDIR}/icu-work" || die
	unzip -qo "${DISTDIR}/unicode-data-${ICU_UNICODE_VER}-UCD.zip" -d "${icu_unicode}/ucd" || die
	unzip -qo "${DISTDIR}/uts39-data-${ICU_UNICODE_VER}.zip" -d "${icu_unicode}/security" || die
	cp "${DISTDIR}/unicode-${ICU_UNICODE_VER}-IdnaMappingTable.txt" \
		"${icu_unicode}/idna/IdnaMappingTable.txt" || die
	for icu_f in sequences zwj-sequences; do
		cp "${DISTDIR}/unicode-emoji-${icu_f}-${ICU_UNICODE_VER}.txt" \
			"${icu_unicode}/emoji/emoji-${icu_f}.txt" || die
	done
	for icu_f in ${ICU_TOOLS_FILES}; do
		cp "${DISTDIR}/icu-${ICU_TOOLS_COMMIT:0:10}-${icu_f//\//-}" "${icu_tools}/${icu_f}" || die
	done
	CC="$(tc-getBUILD_CC)" CXX="$(tc-getBUILD_CXX)" bash "${FILESDIR}/chromium-icu-regen.sh" \
		third_party/icu "${WORKDIR}/icu-work" "${icu_unicode}" "${icu_tools}" "$(makeopts_jobs)" \
		> "${T}/icu-regen.log" 2>&1 || die "Failed to regenerate ICU's generated files (see ${T}/icu-regen.log)"
}

chromium_regen_libcxx() {
	# libc++'s generated headers: the Unicode tables of <format> (from the UCD files libc++ keeps
	# in utils/data/unicode) and <version> (from its feature-test macro list). Regenerate them with
	# libc++'s own scripts. The latter also writes tests and docs, and checks that the test
	# directory exists, which the tarball leaves out: only its header part is run.
	einfo "Regenerating libc++'s generated headers ..."
	local libcxx="${S}/third_party/libc++/src" libcxx_t
	for libcxx_t in escaped_output extended_grapheme_cluster indic_conjunct_break width_estimation; do
		"${EPYTHON}" -B "${libcxx}/utils/generate_${libcxx_t}_table.py" \
			"${libcxx}/include/__format/${libcxx_t}_table.h" || die "Failed to regenerate ${libcxx_t}_table.h"
	done
	# Placeholders for what it checks, removed again (only what was created here).
	local libcxx_d="${libcxx}/test/std" libcxx_made=() libcxx_p
	for libcxx_p in language.support support.limits support.limits.general; do
		libcxx_d+="/${libcxx_p}"
		if [[ ! -d ${libcxx_d} ]]; then
			mkdir "${libcxx_d}" || die
			libcxx_made=( "${libcxx_d}" "${libcxx_made[@]}" )
		fi
	done
	local libcxx_test="${libcxx_d}/version.version.compile.pass.cpp"
	[[ -e ${libcxx_test} ]] || { touch "${libcxx_test}" && libcxx_made=( "${libcxx_test}" "${libcxx_made[@]}" ) ; } || die
	( cd "${libcxx}/utils" && "${EPYTHON}" -B -c \
		'import generate_feature_test_macro_components as g; g.produce_version_header()' ) ||
		die "Failed to regenerate libc++'s <version>"
	for libcxx_p in "${libcxx_made[@]}"; do
		if [[ -d ${libcxx_p} ]]; then rmdir "${libcxx_p}" || die; else rm "${libcxx_p}" || die; fi
	done
}

chromium_regen_vulkan_headers() {
	# The Vulkan headers (third_party/vulkan-headers/src/include: vulkan/vulkan_*.h, vk_video/)
	# are generated from the registry next to them (vk.xml, video.xml) by Vulkan-Docs' genvk.py
	# (SRC_URI). The others there are written by hand (vulkan.h, vk_platform.h, ...) or only used
	# by C++ users (vulkan*.hpp, made by Vulkan-Hpp's generator; none here).
	einfo "Regenerating the Vulkan headers ..."
	local vkh="${S}/third_party/vulkan-headers/src" vkh_gen="${WORKDIR}/vulkan-headers-gen" vkh_f
	mkdir -p "${vkh_gen}" || die
	cp -r "${vkh}/registry/." "${vkh_gen}/" || die
	for vkh_f in genvk.py reflib.py extdependency.py; do
		cp "${DISTDIR}/vulkan-docs-${VULKAN_DOCS_COMMIT:0:10}-${vkh_f}" "${vkh_gen}/${vkh_f}" || die
	done
	for vkh_f in "${ug}/${vkh#"${S}"/}"/include/vulkan/vulkan_*.h; do
		"${EPYTHON}" -B "${vkh_gen}/genvk.py" -registry "${vkh_gen}/vk.xml" -o "${vkh}/include/vulkan" \
			"${vkh_f##*/}" >> "${T}/vulkan-headers.log" 2>&1 || die "genvk.py ${vkh_f##*/} failed"
	done
	for vkh_f in "${ug}/${vkh#"${S}"/}"/include/vk_video/*.h; do
		"${EPYTHON}" -B "${vkh_gen}/genvk.py" -registry "${vkh_gen}/video.xml" -o "${vkh}/include/vk_video" \
			"${vkh_f##*/}" >> "${T}/vulkan-headers.log" 2>&1 || die "genvk.py ${vkh_f##*/} failed"
	done
}

chromium_regen_pdfium_tables() {
	# Generated tables of FreeType and of pdfium's OpenJPEG and libtiff: regenerate them with their
	# generators. FreeType's psnames/pstables.h comes from its src/tools/glnames.py, and pdfium's
	# copy is the same file (third_party/pdfium/third_party/freetype/roll-freetype.sh). OpenJPEG's
	# t1_luts.h and t1_ht_luts.h are the output of its t1_generate_luts.c and t1_ht_generate_luts.c
	# (CMake's t1_generate_luts), libtiff's tif_fax3sm.c that of its tools/mkg3states.c (CMake's
	# "-b -c const"), built with pdfium's tif_fax3.h. libtiff's tiffconf.h is a configure output
	# edited by hand since (it uses Chromium's build_config.h), so it is kept as source.
	einfo "Regenerating FreeType's, OpenJPEG's and libtiff's tables ..."
	local pdfium_tp=third_party/pdfium/third_party pdfium_gen="${T}/pdfium-gen"
	# Their upstream sources (pdfium's own files, such as opj_config.h, are one level up).
	local pdfium_ojp="${pdfium_tp}/libopenjpeg" pdfium_tif="${pdfium_tp}/libtiff" pdfium_inc=()
	if [[ -n ${CHROMIUM_PDFIUM_SRC_SUBDIR} ]]; then
		pdfium_ojp+="/${CHROMIUM_PDFIUM_SRC_SUBDIR}" pdfium_tif+="/${CHROMIUM_PDFIUM_SRC_SUBDIR}"
		pdfium_inc=( -I"${pdfium_tp}/libopenjpeg" -I"${pdfium_tp}/libtiff" )
	fi
	mkdir -p "${pdfium_gen}/include" || die
	"${EPYTHON}" -B third_party/freetype/src/src/tools/glnames.py \
		third_party/freetype/src/src/psnames/pstables.h || die "Failed to regenerate pstables.h"
	cp third_party/freetype/src/src/psnames/pstables.h "${pdfium_tp}/freetype/include/pstables.h" || die
	$(tc-getBUILD_CC) ${CFLAGS} ${CPPFLAGS} -I"${pdfium_ojp}" "${pdfium_inc[@]}" ${LDFLAGS} \
		-o "${pdfium_gen}/t1_generate_luts" "${pdfium_ojp}/t1_generate_luts.c" \
		"${DISTDIR}/openjpeg-${PDFIUM_OPENJPEG_COMMIT:0:10}-t1_ht_generate_luts.c" -lm ||
		die "Failed to build OpenJPEG's t1_generate_luts"
	"${pdfium_gen}/t1_generate_luts" > "${pdfium_gen}/luts.h" || die "Failed to run t1_generate_luts"
	# Its output is t1_luts.h followed by t1_ht_luts.h, which starts with vlc_tbl0.
	sed '/^static const OPJ_UINT16 vlc_tbl0\[/,$d' "${pdfium_gen}/luts.h" > "${pdfium_ojp}/t1_luts.h" &&
		sed -n '/^static const OPJ_UINT16 vlc_tbl0\[/,$p' "${pdfium_gen}/luts.h" \
		> "${pdfium_ojp}/t1_ht_luts.h" || die
	[[ -s ${pdfium_ojp}/t1_ht_luts.h ]] || die "No vlc_tbl0 in the output of t1_generate_luts"
	# mkg3states.c includes libtiff's libport.h (unused here) and tif_config.h for HAVE_UNISTD_H.
	: > "${pdfium_gen}/include/libport.h" || die
	echo "#define HAVE_UNISTD_H 1" > "${pdfium_gen}/include/tif_config.h" || die
	$(tc-getBUILD_CC) ${CFLAGS} ${CPPFLAGS} -I"${pdfium_gen}/include" -I"${pdfium_tif}" "${pdfium_inc[@]}" -I. \
		${LDFLAGS} -o "${pdfium_gen}/mkg3states" "${DISTDIR}/libtiff-${PDFIUM_LIBTIFF_COMMIT:0:10}-mkg3states.c" ||
		die "Failed to build libtiff's mkg3states"
	"${pdfium_gen}/mkg3states" -b -c const "${pdfium_tif}/tif_fax3sm.c" || die "Failed to run mkg3states"
}

chromium_regen_bidi() {
	# chromium-bidi's protocol types and Zod schemas (src/protocol{,-parser}/generated) are made by
	# its tools/update_bidi_types.py with cddlconv from the CDDL in the WebDriver BiDi specs, which
	# the WebDriver BiDi spec's scripts/cddl/generate.js extracts (with parse5): regenerate them from
	# the specs' sources (CHROMIUM_BIDI_SPECS). Upstream formats the output with prettier and eslint
	# afterwards, which only changes the layout; that is left out.
	einfo "Regenerating chromium-bidi's protocol types ..."
	local bidi_spec bidi_p bidi_f bidi_d bidi_cddl="${T}/bidi-cddl" bidi_gen
	for bidi_spec in ${CHROMIUM_BIDI_SPECS}; do
		bidi_p=( ${bidi_spec//:/ } )
		for bidi_f in ${bidi_p[2]//,/ }; do
			bidi_d="${bidi_cddl}/${bidi_p[0]#*/}/src/${bidi_f}"
			mkdir -p "${bidi_d%/*}" || die
			cp "${DISTDIR}/chromium-bidi-${bidi_p[0]#*/}-${bidi_p[1]:0:10}-${bidi_f//\//-}" "${bidi_d}" || die
		done
	done
	bidi_gen="${bidi_cddl}/webdriver-bidi/src/scripts/cddl/generate.js"
	for bidi_spec in ${CHROMIUM_BIDI_SPECS}; do
		bidi_p=( ${bidi_spec//:/ } )
		bidi_f=${bidi_p[2]%%,*} # the spec's source
		# generate.js writes all.cddl (and local.cddl, remote.cddl) to the current directory.
		( cd "${bidi_cddl}/${bidi_p[0]#*/}" &&
			NODE_PATH="${S}/third_party/node/node_modules" node "${bidi_gen}" "src/${bidi_f}" ) ||
			die "Failed to extract the CDDL of ${bidi_p[0]}"
	done
	# update_bidi_types.py runs `cddlconv` (the version it requires).
	mkdir -p "${bidi_cddl}/bin" || die
	ln -s "${BROOT}/usr/bin/cddlconv-${CDDLCONV_VER}" "${bidi_cddl}/bin/cddlconv" || die
	PATH="${bidi_cddl}/bin:${PATH}" "${EPYTHON}" -B "${FILESDIR}/chromium-bidi-types.py" third_party/chromium-bidi \
		"${bidi_cddl}" "${ug}/third_party/chromium-bidi" || die "Failed to regenerate chromium-bidi's protocol types"
}

chromium_regen_skia() {
	# Skia's generated files: regenerate them with its generators. Its GL interface assembly and
	# validation code (src/gpu/ganesh/gl/*Autogen.cpp) with tools/ganesh/gl/interface (Go, offline:
	# a go.mod with just the module it imports, from SRC_URI); the SkSL lexer (SkSLLexer.{h,cpp})
	# with its sksllex, through gn/run_sksllex.py; and its SkSL modules in minified and unoptimized
	# form (src/sksl/generated) with its sksl-minify, through gn/minify_sksl.py. sksl-minify is
	# built with Skia's standalone GN build (skia_compile_modules), which Chromium's skia/BUILD.gn
	# lacks, from the regenerated lexer. src/sksl/spirv.h is Khronos' SPIR-V 1.0 revision 4 header
	# (as published in SPIRV-Headers' first commit, which has no generator or grammar): kept.
	einfo "Regenerating Skia's generated files ..."
	local skia=third_party/skia skia_gen="${WORKDIR}/skia-gen" skia_m skia_mod skia_ver f
	mkdir -p "${skia_gen}/proxy" || die
	printf 'module go.skia.org/skia\n\ngo 1.25\n\nrequire (\n' > "${skia_gen}/go.mod" || die
	for skia_m in ${SKIA_GO_MODULES}; do
		skia_mod=${skia_m%@*} skia_ver=${skia_m#*@}
		mkdir -p "${skia_gen}/proxy/${skia_mod}/@v" || die
		for f in mod zip; do
			cp "${DISTDIR}/gomod-${skia_mod//\//-}@${skia_ver}.${f}" \
				"${skia_gen}/proxy/${skia_mod}/@v/${skia_ver}.${f}" || die
		done
		printf '{"Version":"%s"}\n' "${skia_ver}" > "${skia_gen}/proxy/${skia_mod}/@v/${skia_ver}.info" || die
		echo "${skia_ver}" > "${skia_gen}/proxy/${skia_mod}/@v/list" || die
		printf '\t%s %s\n' "${skia_mod}" "${skia_ver}" >> "${skia_gen}/go.mod" || die
		grep "^${skia_mod} ${skia_ver}[ /]" "${skia}/go.sum" >> "${skia_gen}/go.sum" ||
			die "${skia_m} is not in Skia's go.sum"
	done
	echo ')' >> "${skia_gen}/go.mod" || die
	pushd "${skia}" >/dev/null || die
	GOFLAGS="-mod=mod -modcacherw" GOPROXY="file://${skia_gen}/proxy" GOSUMDB=off GOTOOLCHAIN=local \
		GOCACHE="${skia_gen}/cache" GOPATH="${skia_gen}/path" CGO_ENABLED=0 \
		go run -modfile="${skia_gen}/go.mod" ./tools/ganesh/gl/interface \
		--in_table tools/ganesh/gl/interface/interface.json5 --out_dir src/gpu/ganesh/gl \
		> "${T}/skia-gl-interface.log" 2>&1 || die "Skia's GL interface generator failed (see ${T}/skia-gl-interface.log)"
	popd >/dev/null || die
	# sksllex is a standalone program; run_sksllex.py formats its output with clang-format (Skia's
	# .clang-format). Without a system clang-format (USE=bundled-toolchain), only the layout differs.
	$(tc-getBUILD_CXX) ${CXXFLAGS} ${CPPFLAGS} -std=c++17 -I"${skia}" ${LDFLAGS} \
		-o "${skia_gen}/sksllex" "${skia}"/src/sksl/lex/{Main,NFA,RegexNode,RegexParser,TransitionTable}.cpp ||
		die "Failed to build sksllex"
	if use bundled-toolchain; then
		printf '#!/bin/sh\nexit 0\n' > "${skia_gen}/clang-format" || die
		chmod +x "${skia_gen}/clang-format" || die
	else
		ln -s "$(get_llvm_prefix -b)/bin/clang-format" "${skia_gen}/clang-format" || die
	fi
	"${EPYTHON}" -B "${skia}/gn/run_sksllex.py" "${skia_gen}/sksllex" "${skia_gen}/clang-format" \
		"${skia}/bin/fetch-clang-format" "${skia}/src" || die "Failed to regenerate Skia's SkSL lexer"
	# Only what sksl-minify needs; the host compiler, Skia's no-op raw_ptr.
	local skia_args=(
		is_official_build=true is_debug=false cc=\"$(tc-getBUILD_CC)\" cxx=\"$(tc-getBUILD_CXX)\"
		extra_cflags_c="$(chromium_gn_list ${CFLAGS} ${CPPFLAGS})"
		extra_cflags_cc="$(chromium_gn_list ${CXXFLAGS} ${CPPFLAGS})"
		extra_ldflags="$(chromium_gn_list ${LDFLAGS})"
		skia_compile_modules=true skia_lex=false skia_use_partition_alloc=false
		skia_use_gl=false skia_use_vulkan=false skia_use_dawn=false skia_enable_ganesh=false
		skia_enable_graphite=false skia_use_icu=false skia_use_harfbuzz=false skia_use_expat=false
		skia_use_freetype=false skia_use_fontconfig=false skia_enable_fontmgr_empty=true
		skia_use_libpng_decode=false skia_use_libpng_encode=false skia_use_libjpeg_turbo_decode=false
		skia_use_libjpeg_turbo_encode=false skia_use_libwebp_decode=false skia_use_libwebp_encode=false
		skia_use_libavif=false skia_use_libjxl_decode=false skia_use_zlib=false skia_use_wuffs=false
		skia_use_dng_sdk=false skia_use_piex=false skia_use_xps=false skia_use_perfetto=false
		skia_enable_pdf=false skia_enable_skottie=false skia_enable_svg=false skia_enable_tools=false
	)
	gn gen --root="${skia}" "${skia_gen}/out" --args="${skia_args[*]}" > "${T}/skia-gn.log" 2>&1 ||
		die "gn gen for sksl-minify failed (see ${T}/skia-gn.log)"
	eninja -C "${skia_gen}/out" sksl-minify
	"${EPYTHON}" -B "${skia}/gn/minify_sksl.py" "${skia_gen}/out/sksl-minify" "${skia}/src/sksl/generated" \
		"${skia}"/src/sksl/sksl_*.sksl || die "Failed to regenerate Skia's minified SkSL modules"
}

chromium_regen_v8_keywords() {
	# V8's keyword lookup table (src/parsing/keywords-gen.h) is gperf's output for keywords.txt,
	# rewritten by tools/gen-keywords-gen-h.py and formatted with clang-format (which it runs from
	# v8/third_party/depot_tools): regenerate it with the system gperf. Only the gperf version in a
	# comment differs (the checked-in file is from gperf 3.1).
	einfo "Regenerating V8's keyword table ..."
	mkdir v8/third_party/depot_tools || die
	if use bundled-toolchain; then
		# No system clang-format: leave the output unformatted (only the layout differs).
		printf '#!/bin/sh\nexec cat\n' > v8/third_party/depot_tools/clang-format || die
		chmod +x v8/third_party/depot_tools/clang-format || die
	else
		ln -s "$(get_llvm_prefix -b)/bin/clang-format" v8/third_party/depot_tools/clang-format || die
	fi
	# From v8/, so that clang-format (reading stdin) uses V8's .clang-format.
	( cd v8 && "${EPYTHON}" -B tools/gen-keywords-gen-h.py ) || die "Failed to regenerate V8's keywords-gen.h"
	rm -r v8/third_party/depot_tools || die
}

chromium_regen_sqlite() {
	# SQLite's amalgamation (third_party/sqlite/src/amalgamation) is made from its sources by
	# scripts/generate_amalgamation.py (SQLite's configure and make, with its bootstrap Jim Tcl):
	# regenerate it (files/chromium-sqlite-amalgamation.py), keeping SQLITE_SOURCE_ID.
	einfo "Regenerating SQLite's amalgamation ..."
	CC="$(tc-getBUILD_CC)" "${EPYTHON}" -B "${FILESDIR}/chromium-sqlite-amalgamation.py" third_party/sqlite \
		"${ug}/third_party/sqlite/src/amalgamation" \
		> "${T}/sqlite-amalgamation.log" 2>&1 ||
		die "Failed to regenerate SQLite's amalgamation (see ${T}/sqlite-amalgamation.log)"
}

chromium_regen_wuffs() {
	# Wuffs' C library (third_party/wuffs/src/release/c/wuffs-v0.3.c, which Skia uses to decode
	# GIF) is generated from Wuffs' sources (std/*.wuffs) by its own compiler: regenerate it with
	# "wuffs gen" built from WUFFS_COMMIT (Go, offline, standard library only). Its version
	# metadata, which "wuffs gen" takes from git, is kept (version stamp).
	einfo "Regenerating Wuffs' C library ..."
	local wuffs_src="${WORKDIR}/wuffs-${WUFFS_COMMIT}" wuffs_go="${WORKDIR}/wuffs-go"
	local wuffs_c=third_party/wuffs/src/release/c/wuffs-v${WUFFS_RELEASE_VER%.*}.c
	mkdir -p "${wuffs_go}/bin" || die
	printf 'module github.com/google/wuffs\n\ngo 1.16\n' > "${wuffs_go}/go.mod" || die
	pushd "${wuffs_src}" >/dev/null || die
	local f
	for f in wuffs wuffs-c; do
		GOFLAGS="-mod=mod -modcacherw" GOPROXY=off GOSUMDB=off GOTOOLCHAIN=local CGO_ENABLED=0 \
			GOCACHE="${wuffs_go}/cache" GOPATH="${wuffs_go}/path" \
			go build -modfile="${wuffs_go}/go.mod" -o "${wuffs_go}/bin/${f}" "./cmd/${f}" ||
			die "Failed to build Wuffs' ${f}"
	done
	PATH="${wuffs_go}/bin:${PATH}" wuffs gen -version="${WUFFS_RELEASE_VER}" > "${T}/wuffs-gen.log" 2>&1 ||
		die "wuffs gen failed (see ${T}/wuffs-gen.log)"
	popd >/dev/null || die
	"${EPYTHON}" -c '
import re, sys
old, new = (open(f, encoding="utf-8").read() for f in sys.argv[1:3])
block = re.compile(r"^// WUFFS_VERSION was overridden.*?^#define WUFFS_VERSION_STRING [^\n]*$", re.M | re.S)
if len(block.findall(old)) != 1 or len(block.findall(new)) != 1:
    sys.exit("WUFFS_VERSION block not found")
open(sys.argv[3], "w", encoding="utf-8").write(block.sub(lambda m: block.search(old)[0], new))
' "${ug}/${wuffs_c}" "${wuffs_src}/release/c/${wuffs_c##*/}" "${wuffs_c}" || die "Failed to install Wuffs' C library"
}

chromium_regen_simdutf() {
	# simdutf's single-file amalgamation (third_party/simdutf/simdutf.{h,cpp}) is made from its
	# sources by its singleheader/amalgamate.py: regenerate it. The generation timestamp in the
	# first line (from git) is kept.
	einfo "Regenerating simdutf's amalgamation ..."
	local simdutf_out="${WORKDIR}/simdutf-amalgamation" f
	mkdir -p "${simdutf_out}" || die
	"${EPYTHON}" -B "${WORKDIR}/simdutf-${SIMDUTF_COMMIT}/singleheader/amalgamate.py" --no-zip --no-readme \
		--output-dir "${simdutf_out}" > "${T}/simdutf-amalgamate.log" 2>&1 ||
		die "simdutf's amalgamate.py failed (see ${T}/simdutf-amalgamate.log)"
	for f in simdutf.h simdutf.cpp; do
		{ head -n 1 "${ug}/third_party/simdutf/${f}" && tail -n +2 "${simdutf_out}/${f}"; } > "${T}/${f}" &&
			mv "${T}/${f}" "third_party/simdutf/${f}" || die
	done
}

chromium_regen_re2() {
	# RE2's Unicode tables (unicode_groups.cc, unicode_casefold.cc) are made from Unicode's data
	# files by its make_unicode_{groups,casefold}.py, and its POSIX/Perl classes (perl_groups.cc)
	# by make_perl_groups.pl: regenerate them, from local copies of the data files.
	einfo "Regenerating RE2's Unicode and Perl class tables ..."
	local re2_ucd="${T}/re2-ucd" f
	mkdir -p "${re2_ucd}" || die
	for f in CaseFolding Scripts UnicodeData; do
		cp "${DISTDIR}/unicode-${RE2_UNICODE_VER}-${f}.txt" "${re2_ucd}/${f}.txt" || die
	done
	grep -q "^_UNICODE_DIR = \"https://www.unicode.org/Public/${RE2_UNICODE_VER}/ucd\"$" \
		third_party/re2/src/re2/unicode.py || die "RE2's Unicode version is not ${RE2_UNICODE_VER}"
	pushd third_party/re2/src/re2 >/dev/null || die
	for f in groups casefold; do
		"${EPYTHON}" -B -c '
import sys
sys.path.insert(0, ".")
import unicode
for f in (unicode.CaseGroups, unicode.Scripts, unicode.Categories):
    f.__defaults__ = (sys.argv[1],)
sys.argv = sys.argv[2:]
exec(compile(open(sys.argv[0]).read(), sys.argv[0], "exec"), {"__name__": "__main__"})
' "${re2_ucd}" "make_unicode_${f}.py" > "${T}/unicode_${f}.cc" && mv "${T}/unicode_${f}.cc" "unicode_${f}.cc" ||
			die "Failed to regenerate RE2's unicode_${f}.cc"
	done
	LC_ALL=C perl make_perl_groups.pl > "${T}/perl_groups.cc" && mv "${T}/perl_groups.cc" perl_groups.cc ||
		die "Failed to regenerate RE2's perl_groups.cc"
	popd >/dev/null || die
}

chromium_regen_bison_ragel() {
	# Parsers and scanners generated by Bison and Ragel: regenerate them. Blink's XPath parser
	# (core/xml/xpath_grammar_generated.{cc,h}) with Blink's rule_bison.py; the emoji presentation
	# scanner (third_party/emoji-segmenter, used by Blink's SymbolsIterator) and HarfBuzz's
	# state machines (hb-*.hh from hb-*.rl; used without USE=system-harfbuzz) with Ragel 6, as
	# their makefiles do (HarfBuzz requires 6.10: find_program('ragel', version: '6.10') in its
	# src/meson.build). Blink's css_group_config.json5 says it is
	# generated, but its generator (update_css_ranking.py, from CSS usage statistics) is gone.
	einfo "Regenerating Bison and Ragel output ..."
	PYTHONPATH="third_party/blink/tools:third_party/blink/renderer/build/scripts" "${EPYTHON}" -B \
		third_party/blink/renderer/build/scripts/rule_bison.py third_party/blink/renderer/core/xml/xpath_grammar.y \
		third_party/blink/renderer/core/xml "$(type -P bison)" || die "Failed to regenerate Blink's XPath parser"
	# Ragel 6.10 is ::gentoo's dev-util/ragel-6.10* in slot 0 (ragel) or, next to a Ragel 7 there,
	# the overlay's dev-util/ragel:6 (ragel-6).
	local ragel=ragel-6
	has_version -b "=dev-util/ragel-6.10*:0" && ragel=ragel
	( cd "third_party/emoji-segmenter/$(_chromium_emoji_segmenter_dir)" &&
		"${ragel}" -F1 emoji_presentation_scanner.rl ) ||
		die "Failed to regenerate the emoji presentation scanner"
	if use !system-harfbuzz; then
		pushd third_party/harfbuzz/src/src >/dev/null || die
		local rl
		for rl in *.rl; do
			"${ragel}" -e -F1 -o "${rl%.rl}.hh" "${rl}" || die "Failed to regenerate HarfBuzz's ${rl%.rl}.hh"
		done
		popd >/dev/null || die
	fi
}

chromium_regen_ipcz() {
	# ipcz's message definitions (src/ipcz/node_messages.{cc,h}, test_messages.{cc,h}) are made
	# from its *_messages_generator.h by node_messages.py (jinja2 templates): regenerate them. The
	# script only writes files whose content differs, so empty them first.
	einfo "Regenerating ipcz's message definitions ..."
	local f
	for f in node_messages test_messages; do
		: > "third_party/ipcz/src/ipcz/${f}.cc" && : > "third_party/ipcz/src/ipcz/${f}.h" || die
	done
	( cd third_party/ipcz/src/ipcz && PYTHONPATH="${S}/third_party" "${EPYTHON}" -B node_messages.py --dir=. ) \
		> "${T}/ipcz-messages.log" 2>&1 || die "Failed to regenerate ipcz's messages (see ${T}/ipcz-messages.log)"
}

chromium_regen_blink_emoji() {
	# Blink's emoji property table (third_party/blink/renderer/platform/text/
	# character_emoji_data.h, 160 and later) is made from Unicode's emoji-data.txt by
	# generate_character_emoji_data.py, which downloads it: regenerate it from the file
	# (BLINK_EMOJI_UNICODE_VER), naming the versioned URL it is published at as the source, as the
	# generator does for a download.
	einfo "Regenerating Blink's emoji property table ..."
	"${EPYTHON}" -B - third_party/blink/renderer/platform/text \
		"${DISTDIR}/unicode-${BLINK_EMOJI_UNICODE_VER}-emoji-data.txt" "${BLINK_EMOJI_UNICODE_VER}" <<-EOF ||
		import sys
		sys.path.insert(0, sys.argv[1])
		import generate_character_emoji_data as g
		text = open(sys.argv[2], encoding="utf-8").read()
		header = g.generate_header(text, source_comment=g.VERSIONED_URL_TEMPLATE.format(version=sys.argv[3]))
		open(sys.argv[1] + "/character_emoji_data.h", "w", encoding="utf-8").write(header)
	EOF
		die "Failed to regenerate character_emoji_data.h"
}

chromium_regen_composer() {
	# The IME character composer's table (ui/base/ime/character_composer_data.h) is made from
	# character_composer_sequences.txt by generate_character_composer_data.py: regenerate it.
	einfo "Regenerating the character composer's table ..."
	( cd ui/base/ime && "${EPYTHON}" -B generate_character_composer_data.py character_composer_sequences.txt ) ||
		die "Failed to regenerate character_composer_data.h"
}

chromium_regen_zxcvbn() {
	# zxcvbn's keyboard adjacency graphs (native-src/zxcvbn/adjacency_graphs.{cpp,hpp}) are written
	# by its data-scripts/build_keyboard_adjacency_graphs.py: regenerate them.
	einfo "Regenerating zxcvbn's keyboard adjacency graphs ..."
	local f
	for f in cpp hpp; do
		"${EPYTHON}" -B third_party/zxcvbn-cpp/data-scripts/build_keyboard_adjacency_graphs.py \
			"third_party/zxcvbn-cpp/native-src/zxcvbn/adjacency_graphs.${f}" ||
			die "Failed to regenerate zxcvbn's adjacency_graphs.${f}"
	done
}

chromium_regen_libzip() {
	# libzip's error strings (src/zip_err_str.c) are made from zip.h and zipint.h by its
	# cmake/GenerateZipErrorStrings.cmake: regenerate them, with the include path Chromium's
	# patches/0001-patch-configs.patch changes. Its zipconf.h and config.h are configure output
	# edited by hand since (they use Chromium's build_config.h), so they are kept as source.
	einfo "Regenerating libzip's error strings ..."
	( cd third_party/libzip/src && cmake -DPROJECT_SOURCE_DIR="${S}/third_party/libzip/src" \
		-P cmake/GenerateZipErrorStrings.cmake ) || die "Failed to regenerate libzip's zip_err_str.c"
	sed -i 's|^#include "zipint.h"$|#include "lib/zipint.h"|' third_party/libzip/src/zip_err_str.c || die
	grep -q '^#include "lib/zipint.h"$' third_party/libzip/src/zip_err_str.c || die "zip_err_str.c's include not found"
}

chromium_regen_wayland() {
	if use wayland; then
		# libwayland's include/config.h is the output of its Meson configure: regenerate it.
		# Unlike the checked-in one, it finds glibc's gettid().
		einfo "Regenerating libwayland's config.h ..."
		( chromium_target_env && meson setup "${WORKDIR}/wayland-config" third_party/wayland/src \
			-Dlibraries=true -Dscanner=false -Ddocumentation=false -Dtests=false -Ddtd_validation=false ) \
			> "${T}/wayland-meson.log" 2>&1 ||
			die "libwayland's Meson configure failed (see ${T}/wayland-meson.log)"
		cp "${WORKDIR}/wayland-config/config.h" third_party/wayland/include/config.h || die
	fi
}

chromium_regen_ts_definitions() {
	# TypeScript declarations of extension APIs used by WebUI code are the output of
	# tools/json_schema_compiler (-g ts_definitions) for the schema each names ("Generated from:"):
	# regenerate those that still match their schema. storage, extension_types, metrics_private
	# and web_request were edited by hand since (or lag their schema), and others say they were only
	# partially generated: those are kept as source.
	einfo "Regenerating extension API TypeScript declarations ..."
	local tsd tsd_src tsd_out="${T}/ts-definitions"
	for tsd in $(_chromium_ts_definitions); do
		tsd_src=$(sed -n 's/^ \* Generated from: \([^ ]*\).*/\1/p' "${ug}/${tsd}") || die
		[[ -f ${tsd_src} ]] || die "${tsd} names no schema"
		"${EPYTHON}" -B tools/json_schema_compiler/compiler.py "${tsd_src}" -g ts_definitions --root=. \
			--destdir="${tsd_out}" || die "Failed to regenerate ${tsd}"
		mv "${tsd_out}/${tsd_src%.*}.d.ts" "${tsd}" || die
	done
}

chromium_regen_glic() {
	# Glic's TypeScript API enums (chrome/browser/resources/glic/glic_api/glic_api_generated.ts and
	# the generated block of glic_api.ts) are made from its mojom definitions by
	# glic_api_impl/generate.py (gen_sources.ts, compiled with TypeScript, formatted through
	# depot_tools' clang_format.py): regenerate them, with DevTools' TypeScript in place of the
	# tarball's (pruned) one, and a stand-in for clang_format.py, which can't run from the tarball
	# (its depot_tools lacks modules). Without a system clang-format (USE=bundled-toolchain), the
	# output is left unformatted. glic_api_generated.ts is emptied first: the generator only
	# writes files whose content differs.
	einfo "Regenerating Glic's API enums ..."
	local glic_cf=third_party/depot_tools/clang_format.py
	mv "${glic_cf}" "${T}/clang_format.py" || die
	if use !bundled-toolchain; then
		printf 'import os, sys\nos.execv("%s", ["clang-format"] + sys.argv[1:])\n' \
			"$(get_llvm_prefix -b)/bin/clang-format" > "${glic_cf}" || die
	fi
	ln -s "${BROOT}/usr/lib/typescript/${DEVTOOLS_TS_VER}" third_party/node/node_modules/typescript || die
	: > chrome/browser/resources/glic/glic_api/glic_api_generated.ts || die
	"${EPYTHON}" -B chrome/browser/resources/glic/glic_api_impl/generate.py > "${T}/glic-generate.log" 2>&1 ||
		die "Glic's generate.py failed (see ${T}/glic-generate.log)"
	rm third_party/node/node_modules/typescript || die
	rm -f "${glic_cf}" || die
	mv "${T}/clang_format.py" "${glic_cf}" || die
}

chromium_regen_harfbuzz_tables() {
	if use !system-harfbuzz; then
		# Bundled HarfBuzz's Unicode tables (shaper, UCD and emoji tables) are made from Unicode's
		# data by its src/gen-*.py (with packTab), with the commands their headers name: regenerate
		# them. Kept as source: hb-ot-tag-table.hh (made from Microsoft's and IANA's language tag
		# registries, whose old versions aren't published) and hb-ot-os2-unicode-ranges.hh (from a
		# table copied from the OpenType spec, not in the repository).
		einfo "Regenerating HarfBuzz's Unicode tables ..."
		local hb_ucd="${WORKDIR}/harfbuzz-ucd" hb_out f
		if [[ -n ${HB_UCD_FILES} ]]; then
			"${EPYTHON}" -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[2]).extractall(sys.argv[1])' \
				"${hb_ucd}" "${DISTDIR}/unicode-${HB_UNICODE_VER}-ucd.nounihan.grouped.zip" || die
			mkdir -p "${hb_ucd}/emoji" || die
			for f in ${HB_UCD_FILES}; do
				cp "${DISTDIR}/unicode-${HB_UNICODE_VER}-${f##*/}.txt" "${hb_ucd}/${f}.txt" || die
			done
		else
			"${EPYTHON}" -c 'import sys, zipfile; [zipfile.ZipFile(z).extractall(sys.argv[1]) for z in sys.argv[2:]]' \
				"${hb_ucd}" "${DISTDIR}/unicode-data-${HB_UNICODE_VER}-UCD.zip" \
				"${DISTDIR}/unicode-${HB_UNICODE_VER}-ucd.nounihan.grouped.zip" || die
		fi
		cp "${DISTDIR}/unicode-emoji-test-${HB_UNICODE_VER}.txt" "${hb_ucd}/emoji/emoji-test.txt" || die
		pushd third_party/harfbuzz/src/src >/dev/null || die
		while read -r hb_out f; do
			# shellcheck disable=SC2086
			PYTHONPATH="${WORKDIR}/packtab-${HB_PACKTAB_VER}" "${EPYTHON}" -B ${f//@/${hb_ucd}/} > "${T}/${hb_out}" &&
				mv "${T}/${hb_out}" "${hb_out}" || die "Failed to regenerate HarfBuzz's ${hb_out}"
		done <<-EOF
			hb-ot-shaper-arabic-joining-list.hh gen-arabic-joining-list.py @ArabicShaping.txt @Scripts.txt
			hb-ot-shaper-arabic-pua.hh gen-arabic-pua.py ArabicPUASimplified.txt ArabicPUATraditional.txt
			hb-ot-shaper-arabic-table.hh gen-arabic-table.py @ArabicShaping.txt @UnicodeData.txt @Blocks.txt
			hb-ot-shaper-use-table.hh gen-use-table.py @IndicSyllabicCategory.txt @IndicPositionalCategory.txt @ArabicShaping.txt @DerivedCoreProperties.txt @UnicodeData.txt @Blocks.txt @Scripts.txt ms-use/IndicSyllabicCategory-Additional.txt ms-use/IndicPositionalCategory-Additional.txt
			hb-ucd-table.hh gen-ucd-table.py @ucd.nounihan.grouped.xml hb-script-list.h
			hb-unicode-emoji-table.hh gen-emoji-table.py @emoji/emoji-data.txt @emoji/emoji-test.txt
			hb-ot-shaper-indic-table.cc gen-indic-table.py @IndicSyllabicCategory.txt @IndicPositionalCategory.txt @Blocks.txt
			hb-ot-shaper-vowel-constraints.cc gen-vowel-constraints.py ms-use/IndicShapingInvalidCluster.txt @Scripts.txt
		EOF
		popd >/dev/null || die
	fi
}

# Whether net's effective_tld_names.gperf is checked in (made by hand with tld_cleanup) rather
# than made in the build (161's compiled_action generate_effective_tld_names_gperf). Decided by
# the BUILD.gn, as the checked-in copy is moved out of the tree in src_prepare.
_chromium_tld_gperf_checked_in() {
	! grep -q generate_effective_tld_names_gperf net/base/registry_controlled_domains/BUILD.gn
}

# The directories of the emoji presentation scanner's sources and of chromedriver's atoms, which
# 161 moved (third_party/emoji-segmenter/src to upstream/, third_party/selenium-atoms/atoms.* to
# src/).
_chromium_emoji_segmenter_dir() {
	[[ -d third_party/emoji-segmenter/upstream ]] && echo upstream || echo src
}
_chromium_selenium_atoms_dir() {
	# The directory, not atoms.h: src_prepare moves that out before the atoms are rebuilt.
	[[ -d third_party/selenium-atoms/src ]] && echo third_party/selenium-atoms/src ||
		echo third_party/selenium-atoms
}

chromium_regen_selenium_atoms() {
	if use !prebuilt-chromedriver-atoms; then
		# chromedriver's atoms (third_party/selenium-atoms/atoms.{h,cc}: JavaScript it runs in pages
		# for element commands) are compiled by Selenium's Bazel build with Closure Compiler, which
		# isn't available from source. Build them from Selenium's sources (with Chromium's
		# patch.diff) without it (files/chromium-selenium-atoms.py): each atom's Closure files in
		# dependency order, uncompiled, minified with esbuild. They behave the same, but are much
		# larger, so element commands take about four times as long (USE=prebuilt-chromedriver-atoms
		# keeps upstream's).
		einfo "Building chromedriver's Selenium atoms ..."
		grep -qx "Revision: ${SELENIUM_COMMIT}" third_party/selenium-atoms/README.chromium ||
			die "third_party/selenium-atoms is not from Selenium ${SELENIUM_COMMIT}"
		local selenium="${WORKDIR}/selenium-${SELENIUM_COMMIT}"
		# 161 moved the patch to patches/ and the atoms to src/.
		local patch=third_party/selenium-atoms/patch.diff
		[[ -f ${patch} ]] || patch=third_party/selenium-atoms/patches/patch.diff
		patch -d "${selenium}" -p1 < "${patch}" > "${T}/selenium-patch.log" ||
			die "Failed to apply ${patch}"
		"${EPYTHON}" -B "${FILESDIR}/chromium-selenium-atoms.py" "${selenium}" \
			"${BROOT}/usr/bin/esbuild-${ESBUILD_VER}" "$(_chromium_selenium_atoms_dir)" ||
			die "Failed to build chromedriver's Selenium atoms"
	fi
}

chromium_regen_nasm() {
	# nasm (built from third_party/nasm, as the build's assembler) checks in what its configure
	# and its Perl scripts generate: config/config-linux.h (configure, then Chromium's
	# generate_nasm_configs.py; the checked-in one is from an older configure.ac) and the
	# instruction, register, token, directive and macro tables (make perlreq). Regenerate them;
	# config/config.h is Chromium's own (it includes config-linux.h). Perl's hash order, which
	# only shows in comments of the tables, is fixed.
	einfo "Regenerating nasm's generated files ..."
	pushd third_party/nasm >/dev/null || die
	cp config/config.h "${T}/nasm-config.h" || die
	printf 'print-perlreq:\n\t@echo $(PERLREQ_CLEANABLE)\n' > "${T}/nasm-print.mk" || die
	(
		export PERL_HASH_SEED=0 PERL_PERTURB_KEYS=0
		chromium_target_env && sh autogen.sh && ./configure &&
			mv config/config.h config/config-linux.h && cp "${T}/nasm-config.h" config/config.h &&
			"${EPYTHON}" -B generate_nasm_configs.py &&
			rm -f $(make -s -f Makefile -f "${T}/nasm-print.mk" print-perlreq) && make perlreq &&
			cp "${T}/nasm-config.h" config/config.h
	) > "${T}/nasm-regen.log" 2>&1 || die "Failed to regenerate nasm's generated files (see ${T}/nasm-regen.log)"
	popd >/dev/null || die
	# nasm's copy of zlib checks in zlib's tables, which zlib writes itself: crc32.h (crc32.c
	# with MAKECRCH) and inffixed.h (inflate.c's makefixed() with MAKEFIXED). Built from a copy
	# with the system's zconf.h: nasm's uses nasm's compiler.h, but the tables don't depend on it.
	local nasm_z="${WORKDIR}/nasm-zlib"
	mkdir -p "${nasm_z}/src" || die
	cp third_party/nasm/zlib/*.[ch] "${nasm_z}/src/" && cp "${BROOT}/usr/include/zconf.h" "${nasm_z}/src/" || die
	printf 'void makefixed(void);\nint main(void) { makefixed(); return 0; }\n' > "${nasm_z}/makefixed.c" || die
	(
		cd "${nasm_z}" &&
			$(tc-getBUILD_CC) ${CFLAGS} ${CPPFLAGS} -DMAKECRCH ${LDFLAGS} -o mkcrch src/crc32.c &&
			./mkcrch &&
			# makefixed links crc32.c, which includes crc32.h: the one just made.
			cp crc32.h src/ &&
			$(tc-getBUILD_CC) ${CFLAGS} ${CPPFLAGS} -DMAKEFIXED -Isrc ${LDFLAGS} -o makefixed \
				makefixed.c src/{inflate,inftrees,inffast,adler32,crc32,zutil}.c &&
			./makefixed > inffixed.h
	) > "${T}/nasm-zlib.log" 2>&1 || die "Failed to regenerate nasm's zlib tables (see ${T}/nasm-zlib.log)"
	cp "${nasm_z}"/{crc32.h,inffixed.h} third_party/nasm/zlib/ || die
}

chromium_regen_spirv() {
	# The SPIR-V headers (Chromium's third_party/spirv-headers and SwiftShader's copy) are made
	# from the SPIR-V grammars next to them by SPIRV-Headers' own tools: makeExtinstHeaders.py
	# (the extended instruction set headers) and buildHeaders (spirv.h, spirv.hpp, ...), as its
	# tools/buildHeaders/bin/makeHeaders does. Regenerate them.
	einfo "Regenerating the SPIR-V headers ..."
	local spv spv_bin="${WORKDIR}/spirv-headers-bin"
	mkdir -p "${spv_bin}" || die
	# makeExtinstHeaders.py runs dos2unix on its output.
	printf '#!/bin/sh\nfor f; do sed -i "s/\\r\\$//" "$f"; done\n' > "${spv_bin}/dos2unix" || die
	chmod +x "${spv_bin}/dos2unix" || die
	for spv in third_party/spirv-headers/src third_party/swiftshader/third_party/SPIRV-Headers; do
		local spv_tool="${spv}/tools/buildHeaders"
		$(tc-getBUILD_CXX) ${CXXFLAGS} ${CPPFLAGS} -std=c++17 -I"${spv_tool}/jsoncpp/dist" -I"${spv_tool}" \
			-o "${spv_bin}/buildSpvHeaders" "${spv_tool}"/{main,header,jsonToSpirv}.cpp \
			"${spv_tool}/jsoncpp/dist/jsoncpp.cpp" ${LDFLAGS} || die "Failed to build ${spv}'s buildHeaders"
		( cd "${spv_tool}" && PATH="${spv_bin}:${PATH}" "${EPYTHON}" -B bin/makeExtinstHeaders.py ) \
			>> "${T}/spirv-headers.log" 2>&1 || die "makeExtinstHeaders.py failed for ${spv}"
		( cd "${spv}/include/spirv/unified1" && "${spv_bin}/buildSpvHeaders" -H spirv.core.grammar.json &&
			"${spv_bin}/dos2unix" spirv.* spv.* ) >> "${T}/spirv-headers.log" 2>&1 ||
			die "buildHeaders failed for ${spv}"
	done
}

chromium_regen_swiftshader_vulkan() {
	# SwiftShader's Vulkan headers (third_party/swiftshader/include). The C headers (vulkan_*.h,
	# vk_video/) are made from the registry of their Vulkan-Headers release by Vulkan-Docs'
	# genvk.py; the checked-in core headers were partly reformatted by hand since, which only
	# changes whitespace. The C++ headers (vulkan*.hpp, *.cppm) are made by Vulkan-Hpp's generator;
	# SwiftShader's are Vulkan-Headers' copies, from another Vulkan-Hpp commit and clang-format,
	# with two edits for macOS: they differ in formatting and spelling only.
	# vulkan_profiles.hpp is Vulkan-Profiles' and not used.
	einfo "Regenerating SwiftShader's Vulkan headers ..."
	local sws_inc="${S}/third_party/swiftshader/include" sws_gen="${WORKDIR}/swiftshader-genvk" sws_f sws_v
	for sws_v in core video; do
		local sws_vh=${SWS_VULKAN_HEADERS_COMMIT} sws_docs=${SWS_VULKAN_DOCS_COMMIT}
		[[ ${sws_v} == video ]] && sws_vh=${SWS_VIDEO_HEADERS_COMMIT} sws_docs=${SWS_VIDEO_DOCS_COMMIT}
		mkdir -p "${sws_gen}/${sws_v}" || die
		cp -r "${WORKDIR}/Vulkan-Headers-${sws_vh}/registry/." "${sws_gen}/${sws_v}/" || die
		for sws_f in genvk.py reflib.py extdependency.py; do
			cp "${DISTDIR}/vulkan-docs-${sws_docs:0:10}-${sws_f}" "${sws_gen}/${sws_v}/${sws_f}" || die
		done
	done
	local sws_ug="${ug}/${sws_inc#"${S}"/}"
	for sws_f in "${sws_ug}"/vulkan/vulkan_*.h; do
		"${EPYTHON}" -B "${sws_gen}/core/genvk.py" -registry "${sws_gen}/core/vk.xml" -o "${sws_inc}/vulkan" \
			"${sws_f##*/}" >> "${T}/swiftshader-vulkan.log" 2>&1 || die "genvk.py ${sws_f##*/} failed"
	done
	for sws_f in "${sws_ug}"/vk_video/*.h; do
		"${EPYTHON}" -B "${sws_gen}/video/genvk.py" -registry "${sws_gen}/video/video.xml" -o "${sws_inc}/vk_video" \
			"${sws_f##*/}" >> "${T}/swiftshader-vulkan.log" 2>&1 || die "genvk.py ${sws_f##*/} failed"
	done
	local sws_hpp="${WORKDIR}/Vulkan-Hpp-${SWS_VULKAN_HPP_COMMIT}"
	rmdir "${sws_hpp}"/{Vulkan-Headers,tinyxml2} || die
	ln -s "${WORKDIR}/Vulkan-Headers-${SWS_VULKAN_HEADERS_COMMIT}" "${sws_hpp}/Vulkan-Headers" || die
	ln -s "${WORKDIR}/tinyxml2-${SWS_TINYXML2_COMMIT}" "${sws_hpp}/tinyxml2" || die
	local sws_cf=()
	use bundled-toolchain || sws_cf=( -DVULKAN_HPP_CLANG_FORMAT_PATH_HINT="$(get_llvm_prefix -b)/bin" )
	# Its generators are built with -Werror, which turns new compilers' warnings (GCC 16's
	# -Warray-bounds in libstdc++'s vector<bool>, with -O3) into errors: drop it.
	sed -i 's/ -Wall -Wextra -Wpedantic -Werror )/ -Wall -Wextra -Wpedantic )/' "${sws_hpp}/CMakeLists.txt" || die
	grep -q -- '-Werror' "${sws_hpp}/CMakeLists.txt" && die "Failed to drop Vulkan-Hpp's -Werror"
	cmake -S "${sws_hpp}" -B "${WORKDIR}/vulkan-hpp-build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_C_COMPILER="$(tc-getBUILD_CC)" -DCMAKE_CXX_COMPILER="$(tc-getBUILD_CXX)" \
		-DVULKAN_HPP_GENERATOR_BUILD=ON -DVULKAN_HPP_PRECOMPILE=OFF "${sws_cf[@]}" \
		> "${T}/vulkan-hpp-cmake.log" 2>&1 || die "Failed to configure Vulkan-Hpp (see ${T}/vulkan-hpp-cmake.log)"
	eninja -C "${WORKDIR}/vulkan-hpp-build" VulkanHppGenerator VideoHppGenerator
	( cd "${sws_hpp}" && "${WORKDIR}/vulkan-hpp-build/VulkanHppGenerator" &&
		"${WORKDIR}/vulkan-hpp-build/VideoHppGenerator" ) > "${T}/vulkan-hpp.log" 2>&1 ||
		die "Vulkan-Hpp's generators failed (see ${T}/vulkan-hpp.log)"
	for sws_f in "${sws_ug}"/vulkan/*.{hpp,cppm}; do
		cp "${sws_hpp}/vulkan/${sws_f##*/}" "${sws_inc}/vulkan/${sws_f##*/}" ||
			die "Vulkan-Hpp doesn't generate ${sws_f##*/}"
	done
	# vulkan.hpp names vk::Result once where it should use its namespace macro; SwiftShader, which
	# renames the namespace (VULKAN_HPP_NAMESPACE vkhpp), fixed its copy by hand: do the same.
	grep -q 'result == vk::Result::eSuccess;' "${sws_inc}/vulkan/vulkan.hpp" || die "vk::Result in vulkan.hpp not found"
	sed -i 's/result == vk::Result::eSuccess;/result == Result::eSuccess;/' "${sws_inc}/vulkan/vulkan.hpp" || die
}

chromium_regen_subzero() {
	# Subzero's LLVM (amd64; other arches use SwiftShader's full LLVM): Attributes.gen and
	# Intrinsics.gen, made by llvm-tblgen of the LLVM revision it was taken from, built here
	# (with fixes for today's CMake and libstdc++ that don't affect its output), and DataTypes.h
	# from its configure. Its Config/*.h were configured with other options and edited by hand
	# since (SwiftShader's mallinfo2 and ABI-check changes): kept as source.
	if use amd64; then
		einfo "Regenerating the TableGen'd files of SwiftShader's Subzero LLVM ..."
		local sws_llvm="${WORKDIR}/llvm-${SWS_LLVM_COMMIT}" sws_sz="${S}/third_party/swiftshader/third_party/llvm-subzero"
		sed -i '/cmake_policy(SET CMP0051 OLD)/d' "${sws_llvm}/CMakeLists.txt" || die
		sed -i '/^struct AliasPriorityComparator/,/bool operator()/s/const ValueType &RHS) {/const ValueType \&RHS) const {/' \
			"${sws_llvm}/utils/TableGen/AsmWriterEmitter.cpp" || die
		grep -q 'const ValueType &RHS) const {' "${sws_llvm}/utils/TableGen/AsmWriterEmitter.cpp" ||
			die "Failed to fix AliasPriorityComparator"
		cmake -S "${sws_llvm}" -B "${WORKDIR}/llvm-subzero-build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
			-DCMAKE_C_COMPILER="$(tc-getBUILD_CC)" -DCMAKE_CXX_COMPILER="$(tc-getBUILD_CXX)" \
			-DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DLLVM_TARGETS_TO_BUILD=X86 -DLLVM_INCLUDE_TESTS=OFF \
			-DLLVM_INCLUDE_EXAMPLES=OFF -DLLVM_INCLUDE_DOCS=OFF -DLLVM_ENABLE_TERMINFO=OFF \
			-DLLVM_ENABLE_ZLIB=OFF -DLLVM_ENABLE_LIBXML2=OFF \
			"-DCMAKE_CXX_FLAGS=${CXXFLAGS} -include cstdint -include limits" > "${T}/llvm-subzero-cmake.log" 2>&1 ||
			die "Failed to configure LLVM r290449 (see ${T}/llvm-subzero-cmake.log)"
		eninja -C "${WORKDIR}/llvm-subzero-build" llvm-tblgen
		local sws_tg="${WORKDIR}/llvm-subzero-build/bin/llvm-tblgen" sws_td="${sws_llvm}/include/llvm/IR"
		"${sws_tg}" -gen-attrs -I "${sws_td}" -I "${sws_llvm}/include" "${sws_td}/Attributes.td" \
			-o "${sws_sz}/build/Linux/include/llvm/IR/Attributes.gen" || die "Failed to generate Attributes.gen"
		"${sws_tg}" -gen-intrinsic -I "${sws_td}" -I "${sws_llvm}/include" "${sws_td}/Intrinsics.td" \
			-o "${sws_sz}/build/Linux/include/llvm/IR/Intrinsics.gen" || die "Failed to generate Intrinsics.gen"
		cp "${WORKDIR}/llvm-subzero-build/include/llvm/Support/DataTypes.h" \
			"${sws_sz}/build/Linux/include/llvm/Support/DataTypes.h" || die
	fi
}

chromium_regen_root_stores() {
	# net/cert/root_cert_list_generated.h is made from net/data/ssl/root_stores/root_stores.json
	# by update_root_stores.py (which formats it with clang-format): regenerate it.
	einfo "Regenerating net's root certificate list ..."
	local net_bin="${WORKDIR}/net-bin"
	mkdir -p "${net_bin}" || die
	if use bundled-toolchain; then
		# No system clang-format: leave the output unformatted (only the layout differs).
		printf '#!/bin/sh\nexit 0\n' > "${net_bin}/clang-format" || die
		chmod +x "${net_bin}/clang-format" || die
	else
		ln -s "$(get_llvm_prefix -b)/bin/clang-format" "${net_bin}/clang-format" || die
	fi
	PATH="${net_bin}:${PATH}" "${EPYTHON}" -B net/data/ssl/root_stores/update_root_stores.py \
		> "${T}/update_root_stores.log" 2>&1 || die "update_root_stores.py failed (see ${T}/update_root_stores.log)"
}

chromium_regen_libutf() {
	# libutf's rune type tables (third_party/utf/src/runetype/is*rune.c) are generated from the
	# UnicodeData.txt it ships by its bin/mkrunetype.awk (its Makefile's rule): regenerate them.
	# isalpharune.c was edited by hand since (CJK and Hangul ranges, crbug.com/1184370), so it is
	# kept as source.
	einfo "Regenerating libutf's rune type tables ..."
	cp third_party/utf/src/runetype/isalpharune.c "${T}/isalpharune.c" || die
	( cd third_party/utf/src && LC_ALL=C awk -f bin/mkrunetype.awk share/UnicodeData-9.0.0.txt ) ||
		die "Failed to regenerate libutf's rune type tables"
	cp "${T}/isalpharune.c" third_party/utf/src/runetype/isalpharune.c || die
}

chromium_regen_metrics() {
	# The setup_modules.py shims of tools/metrics (imported by its scripts, which the build runs
	# for histograms and other metrics) are written by its python_support/generate_setup_modules.py:
	# regenerate them (the checked-in ones were reformatted by a Python formatter since).
	einfo "Regenerating tools/metrics' setup_modules.py ..."
	"${EPYTHON}" -B tools/metrics/python_support/generate_setup_modules.py > "${T}/setup_modules.log" ||
		die "Failed to regenerate tools/metrics' setup_modules.py"
}

chromium_regen_vulkan_libs() {
	# The Vulkan loader's and Vulkan-Utility-Libraries' generated sources (dispatch tables,
	# extension and safe-struct code, enum strings) are made from the Vulkan registry by their
	# scripts/generate_source.py, which formats them with clang-format: regenerate them, from
	# third_party/vulkan-headers' registry (the version both are pinned to).
	einfo "Regenerating the Vulkan loader's and utility libraries' generated sources ..."
	local vkl_bin="${WORKDIR}/vulkan-libs-bin" vkl
	mkdir -p "${vkl_bin}" || die
	if use bundled-toolchain; then
		printf '#!/bin/sh\nexit 0\n' > "${vkl_bin}/clang-format" || die
		chmod +x "${vkl_bin}/clang-format" || die
	else
		ln -s "$(get_llvm_prefix -b)/bin/clang-format" "${vkl_bin}/clang-format" || die
	fi
	for vkl in vulkan-loader vulkan-utility-libraries; do
		( cd "third_party/${vkl}/src" && PATH="${vkl_bin}:${PATH}" "${EPYTHON}" -B scripts/generate_source.py \
			"${S}/third_party/vulkan-headers/src/registry" ) >> "${T}/vulkan-libs.log" 2>&1 ||
			die "Failed to regenerate ${vkl}'s sources (see ${T}/vulkan-libs.log)"
	done
}

chromium_regen_openxr() {
	# OpenXR's headers and loader dispatch code (third_party/openxr) are generated from its registry
	# (xr.xml, which the SDK ships) by OpenXR-SDK-Source's genxr.py and src_genxr.py (SRC_URI):
	# regenerate them. Their reflection templates use jinja2 (Chromium's). Without USE=openxr
	# nothing uses them (enable_openxr=false); the checked-in copies stay moved aside.
	if use openxr; then
		einfo "Regenerating OpenXR's generated headers and sources ..."
		local oxr_src="${WORKDIR}/OpenXR-SDK-Source-release-${OPENXR_VER}" oxr="${S}/third_party/openxr/src" oxr_f
		local -a oxr_env=( PYTHONPATH="${oxr_src}/specification/scripts:${oxr_src}/src/scripts:${S}/third_party" )
		for oxr_f in "${oxr}"/include/openxr/openxr{,_platform,_loader_negotiation,_reflection,_reflection_structs,_reflection_parent_structs}.h; do
			env "${oxr_env[@]}" "${EPYTHON}" -B "${oxr_src}/specification/scripts/genxr.py" \
				-registry "${oxr}/specification/registry/xr.xml" -o "${oxr}/include/openxr" -quiet "${oxr_f##*/}" \
				>> "${T}/openxr.log" 2>&1 || die "genxr.py ${oxr_f##*/} failed"
		done
		for oxr_f in "${oxr}"/src/xr_generated_dispatch_table{,_core}.{c,h} "${oxr}"/src/loader/xr_generated_loader.{cpp,hpp}; do
			( cd "${oxr_f%/*}" && env "${oxr_env[@]}" "${EPYTHON}" -B "${oxr_src}/src/scripts/src_genxr.py" \
				-registry "${oxr}/specification/registry/xr.xml" -quiet "${oxr_f##*/}" ) \
				>> "${T}/openxr.log" 2>&1 || die "src_genxr.py ${oxr_f##*/} failed"
		done
	fi
}

chromium_regen_devtools_generated() {
	# DevTools checks in files generated from Blink's and V8's definitions: front_end/generated/
	# (the protocol, ARIA, CSS and deprecation data; since 159 only the CSS data, its build makes
	# the rest; since 160 none, and generate_protocol_resources.py is gone) and models/javascript_metadata/
	# NativeFunctions.ts (from Blink's Web IDL). Regenerate them with DevTools' own scripts (the
	# first gives byte-identical files; NativeFunctions.ts differs: 156's IDL, which DevTools'
	# copy lags behind, and the order of its lists, made deterministic by
	# chromium-156-devtools-natives-sorted.patch). Not regenerated: panels/timeline/components/MetricCompareStrings.ts, "auto-
	# generated" by scripts/generate_metric_compare_strings.js, which is stale (the file has been
	# edited by hand since).
	einfo "Regenerating DevTools' generated files ..."
	pushd third_party/devtools-frontend/src >/dev/null || die
	if [[ -e scripts/deps/generate_protocol_resources.py ]]; then
		"${EPYTHON}" scripts/deps/generate_protocol_resources.py --node-path "$(type -P node)" ||
			die "Failed to regenerate DevTools' protocol resources"
	fi
	# NativeFunctions.ts also needs TypeScript's lib*.d.ts (dev-lang/typescript's) and webidl2's
	# sources (lib/; its dist/ bundle isn't used)
	rm -r node_modules/webidl2/dist || die
	local natives_ts="${T}/javascript-natives"
	mkdir -p "${natives_ts}/node_modules" || die
	ln -s "${BROOT}/usr/lib/typescript/${DEVTOOLS_TS_VER}" "${natives_ts}/node_modules/typescript" || die
	node scripts/javascript_natives/index.js "${S}" "${natives_ts}" ||
		die "Failed to regenerate NativeFunctions.ts"
	popd >/dev/null || die
}

chromium_regen_xnnpack() {
	# XNNPACK (TFLite's CPU kernels) checks in ~9,400 generated micro-kernels (C and assembly);
	# make them from its templates with its own generators instead (see the script).
	einfo "Regenerating XNNPACK's micro-kernels ..."
	"${EPYTHON}" -B "${FILESDIR}/chromium-xnnpack-regen.py" third_party/xnnpack "$(makeopts_jobs)" \
		"${ug}/third_party/xnnpack/build_identifier.c" ||
		die "Failed to regenerate XNNPACK's micro-kernels"
}

chromium_regen_polymer() {
	# Polymer: third_party/polymer/v3_0's reproduce.sh and minify_polymer.sh generate
	# polymer_bundled.min.js from @polymer/polymer and @webcomponents/shadycss (npm's files are
	# their git sources). Do their steps for Polymer, from the git sources, with the rollup and
	# terser above; the result is byte-identical. (The iron-* elements in components-chromium
	# are their git sources, with the same import rewrites and patches.)
	local polymer_dir="${S}/third_party/polymer/v3_0"
	local polymer_build="${WORKDIR}/polymer-build"
	mkdir -p "${polymer_build}/components-chromium" || die
	cp -a "${WORKDIR}/polymer-${POLYMER_VER}" "${polymer_build}/components-chromium/polymer" || die
	cp -a "${WORKDIR}/shadycss-${SHADYCSS_COMMIT}" "${polymer_build}/components-chromium/shadycss" || die
	pushd "${polymer_build}" >/dev/null || die
	# reproduce.sh
	find components-chromium/ -mindepth 2 -maxdepth 2 -name '*.js' -exec sed -i 's/@polymer\//..\//g' {} + || die
	find components-chromium/ -mindepth 3 -maxdepth 3 -name '*.js' -exec sed -i 's/@polymer\//..\/..\//g' {} + || die
	find components-chromium/polymer/ -mindepth 3 -maxdepth 3 -name '*.js' \
		-exec sed -i 's/@webcomponents\//..\/..\/..\//g' {} + || die
	# (chromium.patch also patches an element, which isn't here: only its Polymer part)
	"${EPYTHON}" -c '
import sys
out, cur, keep = [], [], False
for line in open(sys.argv[1]):
    if line.startswith("diff ") or (line.startswith("--- ") and not (cur and cur[-1].startswith("diff "))):
        if keep: out += cur
        cur, keep = [], False
    cur.append(line)
    keep = keep or (line.startswith("+++ ") and "components-chromium/polymer/" in line)
if keep: out += cur
sys.stdout.write("".join(out))' "${polymer_dir}/chromium.patch" > chromium-polymer.patch || die
	patch -p1 -f -g0 --no-backup-if-mismatch < chromium-polymer.patch > "${T}/chromium-polymer.patch.log" ||
		die "Failed to apply chromium-polymer.patch (see ${T}/chromium-polymer.patch.log)"
	# minify_polymer.sh and minify_polymer.py
	patch -p1 -f -g0 --no-backup-if-mismatch < "${polymer_dir}/polymer.patch" > "${T}/polymer.patch.log" ||
		die "Failed to apply polymer.patch (see ${T}/polymer.patch.log)"
	local f
	for f in $(grep -rl "window\['Shady\(DOM\|CSS\)'\]" components-chromium/polymer components-chromium/shadycss); do
		sed -i "s/window\['ShadyDOM'\]/window.ShadyDOM/g; s/window\['ShadyCSS'\]/window.ShadyCSS/g" "${f}" || die
	done
	cp "${polymer_dir}/polymer.js" components-chromium/polymer/ || die
	einfo "Building Polymer's bundle from source ..."
	node "${S}/third_party/node/node_modules/@rollup/wasm-node/dist/bin/rollup" --silent --format esm \
		--input components-chromium/polymer/polymer.js --file polymer_bundled.js || die "rollup failed"
	node "${S}/third_party/node/node_modules/terser/bin/terser" polymer_bundled.js --compress --mangle \
		--module --comments false --define window.HTMLImports=false --define window.ShadyCSS=false \
		--define window.ShadyDOM=false --define window.Polymer.legacyOptimizations=false \
		--output polymer_bundled.min.js || die "terser failed"
	popd >/dev/null || die
	cp "${polymer_build}/polymer_bundled.min.js" "${polymer_dir}/components-chromium/polymer/" ||
		die "Failed to copy polymer_bundled.min.js"
}

chromium_regen_devtools_lit() {
	# DevTools' lit (front_end/third_party/lit/lib/*.js): what its rebuild.sh does (tsc of
	# src/*.ts, then its rollup.config.mjs, whose .d.ts outputs are kept as they are), with the
	# lit packages dev-util/chromium-node-modules built and the rollup, @rollup/plugin-node-resolve
	# and terser above.
	local devtools_lit="${S}/third_party/devtools-frontend/src/front_end/third_party/lit"
	local cnm_lit="${cnm_dir}/build/devtools-lit/node_modules"
	found=$("${EPYTHON}" -c 'import json, sys; print(json.load(open(sys.argv[1]))["dependencies"]["lit"])' \
		"${devtools_lit}/package.json") || die "Failed to read DevTools' lit version"
	local cnm_lit_ver
	cnm_lit_ver=$("${EPYTHON}" -c 'import json, sys; print(json.load(open(sys.argv[1]))["version"])' \
		"${cnm_lit}/lit/package.json") || die
	[[ ${found} == "${cnm_lit_ver}" ]] ||
		die "DevTools' lit is ${found}, dev-util/chromium-node-modules has ${cnm_lit_ver}"
	local lit_build="${WORKDIR}/devtools-lit"
	mkdir -p "${lit_build}/node_modules/@rollup/plugin-terser" "${lit_build}/node_modules/rollup-plugin-dts" || die
	cp -r "${devtools_lit}/src" "${devtools_lit}/rollup.config.mjs" "${lit_build}/" || die
	cp -r "${cnm_lit}/." "${lit_build}/node_modules/" || die
	ln -s "${S}/third_party/chromium-bidi/node_modules/@rollup/plugin-node-resolve" \
		"${lit_build}/node_modules/@rollup/plugin-node-resolve" || die
	ln -s "${S}/third_party/node/node_modules/terser" "${lit_build}/node_modules/terser" || die
	cp "${FILESDIR}/chromium-rollup-plugin-terser.mjs" "${lit_build}/node_modules/@rollup/plugin-terser/index.mjs" || die
	echo '{"name": "@rollup/plugin-terser", "exports": "./index.mjs"}' \
		> "${lit_build}/node_modules/@rollup/plugin-terser/package.json" || die
	echo 'export default () => ({ name: "dts" });' > "${lit_build}/node_modules/rollup-plugin-dts/index.mjs" || die
	echo '{"name": "rollup-plugin-dts", "exports": "./index.mjs"}' \
		> "${lit_build}/node_modules/rollup-plugin-dts/package.json" || die
	echo 'import c from "./rollup.config.mjs"; export default c.filter(e => !e.input.endsWith(".d.ts"));' \
		> "${lit_build}/js.config.mjs" || die
	pushd "${lit_build}" >/dev/null || die
	einfo "Building DevTools' lit bundle from source ..."
	# (--noCheck: the lit packages above come without type declarations)
	"${tsgo_dir}/tsc" --ignoreConfig --skipLibCheck --noCheck -d -t esnext -m esnext --moduleResolution bundler \
		src/*.ts ||
		die "tsc failed"
	node "${S}/third_party/node/node_modules/@rollup/wasm-node/dist/bin/rollup" -c js.config.mjs --silent ||
		die "rollup failed"
	popd >/dev/null || die
	for f in "${lit_build}"/lib/*.js; do
		[[ -f ${ug}/${devtools_lit#"${S}"/}/lib/${f##*/} ]] || die "Unexpected DevTools lit output ${f##*/}"
		cp "${f}" "${f}.map" "${devtools_lit}/lib/" || die
	done
}

chromium_regen_devtools_codemirror() {
	# DevTools' codemirror.next (codemirror.next.js, chunk/*.js): what its rebuild.sh does (tsc of
	# bundle.ts, then its rollup.config.mjs; the .d.ts output is kept), with the packages
	# dev-util/chromium-node-modules built from source and the tools above. (Of chunk/, css.js,
	# html.js and javascript.js are stale: nothing uses them.)
	local devtools_cm="${S}/third_party/devtools-frontend/src/front_end/third_party/codemirror.next"
	local cm_build="${WORKDIR}/devtools-codemirror"
	mkdir -p "${cm_build}/node_modules/@rollup/plugin-terser" "${cm_build}/node_modules/rollup-plugin-dts" || die
	cp "${devtools_cm}/bundle.ts" "${devtools_cm}/rollup.config.mjs" "${cm_build}/" || die
	cp -r "${cnm_dir}/build/devtools-codemirror/node_modules/." "${cm_build}/node_modules/" || die
	ln -s "${S}/third_party/chromium-bidi/node_modules/@rollup/plugin-node-resolve" \
		"${cm_build}/node_modules/@rollup/plugin-node-resolve" || die
	ln -s "${S}/third_party/node/node_modules/terser" "${cm_build}/node_modules/terser" || die
	cp "${FILESDIR}/chromium-rollup-plugin-terser.mjs" "${cm_build}/node_modules/@rollup/plugin-terser/index.mjs" || die
	echo '{"name": "@rollup/plugin-terser", "exports": "./index.mjs"}' \
		> "${cm_build}/node_modules/@rollup/plugin-terser/package.json" || die
	echo 'export default () => ({ name: "dts" });' > "${cm_build}/node_modules/rollup-plugin-dts/index.mjs" || die
	echo '{"name": "rollup-plugin-dts", "exports": "./index.mjs"}' \
		> "${cm_build}/node_modules/rollup-plugin-dts/package.json" || die
	echo 'import c from "./rollup.config.mjs"; export default c.filter(e => !e.input.endsWith(".d.ts"));' \
		> "${cm_build}/js.config.mjs" || die
	pushd "${cm_build}" >/dev/null || die
	einfo "Building DevTools' codemirror.next bundle from source ..."
	# (--noCheck: TypeScript 6 is stricter than the packages' own compiler)
	"${BROOT}/usr/bin/tsc-${DEVTOOLS_TS_VER}" -t esnext -m esnext --moduleResolution bundler --ignoreConfig \
		--skipLibCheck --noCheck bundle.ts || die "tsc failed for codemirror.next"
	node "${S}/third_party/node/node_modules/@rollup/wasm-node/dist/bin/rollup" -c js.config.mjs \
		> rollup.log 2>&1 || die "rollup failed for codemirror.next: $(<rollup.log)"
	# every import must be bundled
	grep -q 'Unresolved dependencies' rollup.log && die "codemirror.next: $(<rollup.log)"
	popd >/dev/null || die
	local cm_rel
	for f in "${cm_build}"/codemirror.next.js "${cm_build}"/chunk/*.js; do
		cm_rel=${f#"${cm_build}"/}
		[[ -f ${ug}/${devtools_cm#"${S}"/}/${cm_rel} ]] || die "Unexpected codemirror.next output ${cm_rel}"
		cp "${f}" "${devtools_cm}/${cm_rel}" || die
		cp "${f}.map" "${devtools_cm}/${cm_rel}.map" || die
	done
}

chromium_regen_web_vitals() {
	# DevTools' web-vitals (front_end/third_party/web-vitals): package/src is web-vitals' source
	# with DevTools' patches; compile it as its rebuild.sh does.
	local web_vitals="${S}/third_party/devtools-frontend/src/front_end/third_party/web-vitals/package"
	rm -r "${web_vitals}/dist/modules" || die
	"${tsgo_dir}/tsc" --ignoreConfig --skipLibCheck -d -t esnext -m esnext --moduleResolution bundler --strict \
		--outDir "${web_vitals}/dist/modules/" "${web_vitals}"/src/*/*.ts "${web_vitals}/src/index.ts" ||
		die "tsc failed for web-vitals"
}

chromium_regen_third_party_web() {
	# DevTools' third-party-web: its rebuild.sh's bundle of the package (hand-written lib/, data)
	pushd "${S}/third_party/devtools-frontend/src/front_end/third_party/third-party-web" >/dev/null || die
	"${BROOT}/usr/bin/esbuild-${ESBUILD_VER}" --bundle package/nostats-subset.js --format=esm --outdir=lib \
		--log-level=warning || die "esbuild failed for third-party-web"
	popd >/dev/null || die
}

chromium_regen_client_variations() {
	# ClientVariations.js (DevTools' copy of components/variations/proto/devtools/client_variations.js,
	# Chromium's X-Client-Data header parser): generated by update_client_variations.py from the
	# TypeScript ts-proto makes of client_variations.proto. Generate it the same way, with the
	# protoc wrapper (with the system protoc), the tools above, and (for its tsc step) the native
	# TypeScript compiler.
	local cv_tmp="${S}/.gentoo-client-variations"
	mkdir -p "${cv_tmp}" || die
	"${EPYTHON}" "${S}/tools/protoc_wrapper/protoc_wrapper.py" client_variations.proto \
		--protoc "${BROOT}/usr/bin/protoc" --proto-in-dir "${S}/components/variations/proto" \
		--ts-out-dir "${cv_tmp}" --protoc-gen-ts "${S}/tools/protoc_wrapper/protoc-gen-ts_proto.py" \
		--import-dir="${S}/third_party/protobuf/src" || die "protoc failed for client_variations.proto"
	"${EPYTHON}" - "${S}" "${tsgo_dir}/tsc" "${cv_tmp}/client_variations.ts" <<-'EOF' || die "Failed to generate ClientVariations.js"
		import os, subprocess, sys
		src, tsc, proto_ts = sys.argv[1:]
		devtools = os.path.join(src, "components/variations/proto/devtools")
		sys.path.insert(0, devtools)
		import update_client_variations as ucv
		run_node = ucv.node.RunNode
		def run(cmd, *args, **kwargs):
		    if cmd[0] == "TSC":
		        return subprocess.run([tsc, "--noCheck"] + cmd[1:], check=True)
		    return run_node(cmd, *args, **kwargs)
		ucv.node.RunNode = run
		ucv.node_modules.PathToTypescript = lambda: "TSC"
		out = os.path.join(devtools, "client_variations.js")
		ucv.generate_bundle(os.path.join(devtools, "client_variations_uncompiled.ts"), proto_ts, out)
	EOF
	cp "${S}/components/variations/proto/devtools/client_variations.js" \
		"${S}/third_party/devtools-frontend/src/front_end/third_party/chromium/client-variations/ClientVariations.js" || die
	rm -r "${cv_tmp}" || die
}

chromium_regen_ffmpeg() {
	# FFmpeg's configuration (config.h, config.asm, the codec/format lists, ...) is the output of
	# its configure script, as Chromium's media/ffmpeg/scripts/build_ffmpeg.py runs it, checked
	# in per branding and architecture. Regenerate the one this build uses
	# (files/chromium-ffmpeg-config.py). ppc64 builds use the openpower patches' configuration.
	local ffmpeg_arch
	case ${ARCH} in
		amd64) ffmpeg_arch=x64 ;;
		arm64) ffmpeg_arch=arm64 ;;
	esac
	if [[ -n ${ffmpeg_arch} ]]; then
		local ffmpeg_branding=$( (use bindist || use proprietary-codecs) && echo Chrome || echo Chromium)
		einfo "Regenerating FFmpeg's ${ffmpeg_branding} configuration for ${ffmpeg_arch} ..."
		local ffmpeg_bin="${T}/ffmpeg-bin"
		mkdir -p "${ffmpeg_bin}" || die
		# Like Chromium's scripts (robo_lib's EnsureNoMakeInfo): without makeinfo.
		printf '#!/bin/sh\nexit 1\n' > "${ffmpeg_bin}/makeinfo" || die
		chmod +x "${ffmpeg_bin}/makeinfo" || die
		# build_ffmpeg.py runs configure with clang, clang++ and ld.lld from PATH.
		local ffmpeg_llvm
		if use bundled-toolchain; then
			ffmpeg_llvm="${S}/third_party/llvm-build/Release+Asserts/bin"
		else
			ffmpeg_llvm="$(get_llvm_prefix -b)/bin"
		fi
		( chromium_target_env && PATH="${ffmpeg_bin}:${ffmpeg_llvm}:${PATH}" "${EPYTHON}" -B \
			"${FILESDIR}/chromium-ffmpeg-config.py" "${S}" "${WORKDIR}/ffmpeg-config" "${ffmpeg_branding}" \
			"${ffmpeg_arch}" ) > "${T}/ffmpeg-config.log" 2>&1 || die "Failed to regenerate FFmpeg's configuration (see ${T}/ffmpeg-config.log)"
	fi
}

chromium_regen_libaom() {
	# libaom's configuration (source/config/linux/<arch>/config: aom_config.*, the *_rtcd.h headers)
	# is the output of its CMake configure, as Chromium's cmake_update.sh runs it (for all
	# platforms, some with cross toolchains): regenerate the one for this arch the same way, and
	# wedge_masks_data.inc with libaom's tools/gen_wedge_masks_data.py, first, as the CMake
	# configure lists it as a source. aom_version.h is a version stamp, kept.
	"${EPYTHON}" -B third_party/libaom/source/libaom/tools/gen_wedge_masks_data.py > "${T}/libaom-wedge.log" ||
		die "Failed to regenerate libaom's wedge_masks_data.inc"
	local aom_cfg
	case ${ARCH} in
		amd64) aom_cfg=x64 ;;
		arm64) aom_cfg=arm64-cpu-detect ;;
	esac
	if [[ -n ${aom_cfg} ]]; then
		einfo "Regenerating libaom's configuration for ${aom_cfg} ..."
		local aom_args=(
			-DCONFIG_SIZE_LIMIT=1 -DDECODE_HEIGHT_LIMIT=16384 -DDECODE_WIDTH_LIMIT=16384
			-DCONFIG_AV1_ENCODER=1 -DCONFIG_AV1_DECODER=0 -DCONFIG_AV1_HIGHBITDEPTH=0
			-DCONFIG_REALTIME_ONLY=1 -DCONFIG_AV1_TEMPORAL_DENOISING=0 -DCONFIG_DENOISE=0
			-DCONFIG_QUANT_MATRIX=0
		)
		if [[ ${aom_cfg} == x64 ]]; then
			aom_args+=( "-DAOM_RTCD_FLAGS=--require-mmx;--require-sse;--require-sse2;--require-sse3" )
		else
			aom_args=( -DCMAKE_TOOLCHAIN_FILE=../source/libaom/cmake/toolchains/arm64-linux-clang.cmake "${aom_args[@]}" )
		fi
		# Configured where cmake_update.sh does: the command line ends up in aom_config.c.
		mkdir -p third_party/libaom/build.gentoo || die
		pushd third_party/libaom/build.gentoo >/dev/null || die
		( chromium_target_env && LC_ALL=C cmake ../source/libaom "${aom_args[@]}" ) \
			> "${T}/libaom-cmake.log" 2>&1 || die "Failed to configure libaom (see ${T}/libaom-cmake.log)"
		if [[ ${aom_cfg} == x64 ]]; then
			grep -E "#define [A-Z0-9_]+ [01]" config/aom_config.h |
				awk '{print "%define " $2 " " $3}' > config/aom_config.asm || die
		fi
		cp config/aom_config.{h,c,asm} config/*_rtcd.h "../source/config/linux/${aom_cfg}/config/" || die
		popd >/dev/null || die
		rm -r third_party/libaom/build.gentoo || die
	fi
}

chromium_regen_dav1d() {
	# dav1d's configuration (config/linux/<arch>/config.{h,asm}) is the output of its Meson setup,
	# as Chromium's generate_configs.py runs it: regenerate the one for this arch with that
	# script's own GenerateConfig(). version/vcs_version.h is a version stamp, kept.
	local dav1d_args
	case ${ARCH} in
		amd64) dav1d_args='"config/linux/x64", env' ;;
		arm64) dav1d_args='"config/linux/arm64", env, ["--cross-file", "../crossfiles/arm64.crossfile"]' ;;
	esac
	if [[ -n ${dav1d_args} ]]; then
		einfo "Regenerating dav1d's configuration ..."
		local dav1d_llvm
		if use bundled-toolchain; then
			dav1d_llvm="${S}/third_party/llvm-build/Release+Asserts/bin"
		else
			dav1d_llvm="$(get_llvm_prefix -b)/bin"
		fi
		( cd third_party/dav1d && chromium_target_env && PATH="${dav1d_llvm}:${PATH}" "${EPYTHON}" -B -c \
			"import os, generate_configs as g; env = dict(os.environ); env['CC'] = 'clang'; g.GenerateConfig(${dav1d_args})" ) \
			> "${T}/dav1d-config.log" 2>&1 || die "Failed to regenerate dav1d's configuration (see ${T}/dav1d-config.log)"
	fi
}

chromium_regenerate() {
	# The compilers and flags of the build tools and configure runs (see chromium_regen_env).
	local -x CC=${CC} CXX=${CXX} CFLAGS=${CFLAGS} CXXFLAGS=${CXXFLAGS} CPPFLAGS=${CPPFLAGS} \
		LDFLAGS=${LDFLAGS} FFLAGS=${FFLAGS} FCFLAGS=${FCFLAGS}
	local chromium_target_vars
	chromium_regen_env
	# The checked-in generated files (see chromium_regenerated_outputs)
	local ug="${WORKDIR}/upstream-generated"

	local tsgo_dir="${S}/third_party/typescript/linux-amd64/src/lib" found
	local cnm_dir="${BROOT}/usr/lib/chromium-node-modules/${PV%%.*}"

	# Glic's alone first (it swaps files in third_party/depot_tools and node_modules, which others
	# use); the rest in parallel (see chromium_regen_steps), then the unbundling.
	chromium_regen_steps glic
	# (The longest first.)
	chromium_regen_steps icu skia nasm xnnpack swiftshader_vulkan subzero spirv vulkan_libs \
		vulkan_headers devtools_generated ffmpeg libaom dav1d bidi pdfium_tables libcxx v8_keywords \
		sqlite wuffs simdutf re2 bison_ragel harfbuzz_tables ipcz composer zxcvbn libzip wayland \
		ts_definitions selenium_atoms root_stores libutf metrics openxr polymer devtools_lit \
		devtools_codemirror web_vitals third_party_web client_variations \
		${BLINK_EMOJI_UNICODE_VER:+blink_emoji}

	chromium_unbundle
}

chromium_unbundle() {
	# remove_bundled_libraries.py walks the source tree and looks for paths containing the substring 'third_party'
	# whitelist matches use the right-most matching path component, so we need to whitelist from that point down.
	local keeplibs=(
		base/third_party/cityhash
		base/third_party/double_conversion
		base/third_party/icu
		base/third_party/nspr
		base/third_party/superfasthash
		base/third_party/symbolize
		base/third_party/xdg_user_dirs
		buildtools/third_party/libc++
		buildtools/third_party/libc++abi
		net/third_party/mozilla_security_manager
		net/third_party/quic
		net/third_party/uri_template
		third_party/abseil-cpp
		third_party/angle
		third_party/angle/src/common/third_party/xxhash
		third_party/angle/src/third_party/ceval
		third_party/angle/src/third_party/libXNVCtrl
		third_party/angle/src/third_party/volk
		third_party/anonymous_tokens
		third_party/apple_apsl
		third_party/axe-core
		third_party/blink
		third_party/boringssl
		third_party/boringssl/src/third_party/fiat
		third_party/breakpad
		third_party/breakpad/breakpad/src/third_party/curl
		third_party/brotli
		third_party/catapult
		third_party/catapult/common/py_vulcanize/third_party/rcssmin
		third_party/catapult/common/py_vulcanize/third_party/rjsmin
		third_party/catapult/third_party/beautifulsoup4-4.9.3
		third_party/catapult/third_party/html5lib-1.1
		third_party/catapult/third_party/polymer
		third_party/catapult/third_party/six
		third_party/catapult/third_party/typ
		third_party/catapult/tracing/third_party/d3
		third_party/catapult/tracing/third_party/gl-matrix
		third_party/catapult/tracing/third_party/jpeg-js
		third_party/catapult/tracing/third_party/jszip
		third_party/catapult/tracing/third_party/mannwhitneyu
		third_party/catapult/tracing/third_party/oboe
		third_party/catapult/tracing/third_party/pako
		third_party/ced
		third_party/chromium-bidi
		third_party/cld_3
		third_party/closure_compiler
		third_party/compiler-rt # Since M137 atomic is required; we could probably unbundle this as a target of opportunity.
		third_party/content_analysis_sdk
		third_party/cpuinfo
		third_party/crabbyavif
		third_party/crashpad
		third_party/crashpad/crashpad/third_party/lss
		third_party/crashpad/crashpad/third_party/zlib
		third_party/crc32c
		third_party/cros_system_api
		third_party/d3
		third_party/dav1d
		third_party/dawn
		third_party/dawn/third_party/gn/webgpu-cts
		third_party/dawn/third_party/OpenGL-Registry
		third_party/dawn/third_party/renderdoc
		third_party/dawn/third_party/webgpu-headers
		third_party/depot_tools
		third_party/devscripts
		third_party/devtools-frontend
		third_party/devtools-frontend/src/front_end/third_party/acorn
		third_party/devtools-frontend/src/front_end/third_party/additional_readme_paths.json
		third_party/devtools-frontend/src/front_end/third_party/axe-core
		third_party/devtools-frontend/src/front_end/third_party/chromium
		third_party/devtools-frontend/src/front_end/third_party/codemirror
		third_party/devtools-frontend/src/front_end/third_party/csp_evaluator
		third_party/devtools-frontend/src/front_end/third_party/diff
		third_party/devtools-frontend/src/front_end/third_party/i18n
		third_party/devtools-frontend/src/front_end/third_party/intl-messageformat
		third_party/devtools-frontend/src/front_end/third_party/json5
		third_party/devtools-frontend/src/front_end/third_party/legacy-javascript
		third_party/devtools-frontend/src/front_end/third_party/lighthouse
		third_party/devtools-frontend/src/front_end/third_party/lit
		third_party/devtools-frontend/src/front_end/third_party/marked
		third_party/devtools-frontend/src/front_end/third_party/puppeteer
		third_party/devtools-frontend/src/front_end/third_party/puppeteer/package/lib/third_party/mitt
		third_party/devtools-frontend/src/front_end/third_party/puppeteer/package/lib/third_party/parsel-js
		third_party/devtools-frontend/src/front_end/third_party/puppeteer/package/lib/third_party/rxjs
		third_party/devtools-frontend/src/front_end/third_party/puppeteer/package/lib/third_party/urlpattern-polyfill
		third_party/devtools-frontend/src/front_end/third_party/source-map-scopes-codec
		third_party/devtools-frontend/src/front_end/third_party/third-party-web
		third_party/devtools-frontend/src/front_end/third_party/vscode.web-custom-data
		third_party/devtools-frontend/src/front_end/third_party/wasmparser
		third_party/devtools-frontend/src/front_end/third_party/web-vitals
		third_party/devtools-frontend/src/third_party
		third_party/dom_distiller_js
		third_party/dragonbox
		third_party/eigen3
		third_party/emoji-segmenter
		third_party/farmhash
		third_party/fast_float
		third_party/fdlibm
		third_party/federated_compute/chromium/fcp/confidentialcompute
		third_party/federated_compute/chromium/fcp/protos
		third_party/federated_compute/chromium/fcp/secagg
		third_party/federated_compute/chromium/fcp/client
		third_party/federated_compute/src/fcp/base
		third_party/federated_compute/src/fcp/confidentialcompute
		third_party/federated_compute/src/fcp/protos
		third_party/federated_compute/src/fcp/client
		third_party/federated_compute/src/fcp/secagg
		third_party/federated_compute/third_party/googleapis/src/google
		third_party/federated_compute/third_party/tensorflow-federated
		third_party/federated_compute/third_party/protodatastore-cpp
		third_party/ffmpeg
		third_party/fft2d
		third_party/flatbuffers
		third_party/fp16
		third_party/freetype
		third_party/fusejs
		third_party/fxdiv
		third_party/gemmlowp
		third_party/google_input_tools
		third_party/google_input_tools/third_party/closure_library
		third_party/google_input_tools/third_party/closure_library/third_party/closure
		third_party/googletest
		third_party/gperf # We symlink system gperf, but this will purge the symlink since we tidy up afterwards.
		third_party/highway
		third_party/hunspell
		third_party/iamf_tools
		third_party/ink/src/ink/brush
		third_party/ink/src/ink/color
		third_party/ink/src/ink/geometry
		third_party/ink/src/ink/rendering
		third_party/ink/src/ink/rendering/skia/common_internal
		third_party/ink/src/ink/rendering/skia/native
		third_party/ink/src/ink/rendering/skia/native/internal
		third_party/ink/src/ink/strokes
		third_party/ink/src/ink/types
		third_party/inspector_protocol
		third_party/ipcz
		third_party/jinja2
		third_party/jsoncpp
		third_party/khronos
		third_party/lens_server_proto
		third_party/leveldatabase
		third_party/libaddressinput
		third_party/libaom
		third_party/libaom/source/libaom/third_party/fastfeat
		third_party/libaom/source/libaom/third_party/vector
		third_party/libaom/source/libaom/third_party/x86inc
		third_party/libc++
		third_party/libdrm
		third_party/libgav1
		third_party/libjingle
		third_party/libpfm4
		third_party/libphonenumber
		third_party/libpng
		third_party/libsecret
		third_party/libsrtp
		third_party/libsync
		third_party/libtess2/libtess2
		third_party/libtess2/src/Include
		third_party/libtess2/src/Source
		third_party/liburlpattern
		third_party/libva_protected_content
		third_party/libvpx
		third_party/libvpx/source/libvpx/third_party/x86inc
		third_party/libwebm
		third_party/libx11
		third_party/libxcb-keysyms
		third_party/libxml/chromium
		third_party/libyuv
		third_party/libzip
		third_party/lit
		third_party/llvm-libc
		third_party/llvm-libc/src/shared/
		third_party/lottie
		third_party/lss
		third_party/lzma_sdk
		third_party/mako
		third_party/markupsafe
		third_party/material_color_utilities
		third_party/metrics_proto
		third_party/minigbm
		third_party/ml_dtypes
		third_party/modp_b64
		third_party/nasm
		third_party/nearby
		third_party/neon_2_sse
		third_party/node
		third_party/oak/chromium/proto
		third_party/oak/chromium/proto/attestation
		third_party/omnibox_proto
		third_party/one_euro_filter
		third_party/openscreen
		third_party/openscreen/src/third_party/
		third_party/openscreen/src/third_party/tinycbor/src/src
		third_party/openxr
		third_party/opus
		third_party/ots
		third_party/pdfium
		third_party/pdfium/third_party/agg23
		third_party/pdfium/third_party/bigint
		third_party/pdfium/third_party/freetype
		third_party/pdfium/third_party/lcms
		third_party/pdfium/third_party/libopenjpeg
		third_party/pdfium/third_party/libtiff
		third_party/perfetto
		third_party/perfetto/protos/third_party/android
		third_party/perfetto/protos/third_party/chromium
		third_party/perfetto/protos/third_party/pprof
		third_party/perfetto/protos/third_party/primes
		third_party/perfetto/protos/third_party/simpleperf
		third_party/pffft
		third_party/ply
		third_party/polymer
		third_party/private_membership
		third_party/private-join-and-compute
		third_party/protobuf
		third_party/protobuf/third_party/utf8_range
		third_party/pthreadpool
		third_party/puffin
		third_party/pyjson5
		third_party/pyyaml
		third_party/rapidhash
		third_party/re2
		third_party/readability
		third_party/rnnoise
		third_party/rust
		third_party/ruy
		third_party/s2cellid
		third_party/search_engines_data
		third_party/securemessage
		third_party/selenium-atoms
		third_party/sentencepiece
		third_party/sentencepiece/src/third_party/darts_clone
		third_party/shell-encryption
		third_party/simdutf
		third_party/simplejson
		third_party/six
		third_party/skia
		third_party/skia/include/third_party/vulkan
		third_party/smhasher
		third_party/snappy
		third_party/spirv-headers
		third_party/spirv-tools
		third_party/sqlite
		third_party/swiftshader
		third_party/swiftshader/third_party/astc-encoder
		third_party/swiftshader/third_party/llvm-subzero
		third_party/swiftshader/third_party/marl
		third_party/swiftshader/third_party/SPIRV-Headers/include/spirv
		third_party/swiftshader/third_party/SPIRV-Tools
		third_party/swiftshader/third_party/subzero
		third_party/tensorflow_models
		third_party/tensorflow-text
		third_party/tflite
		third_party/tflite/src/third_party/fft2d
		third_party/tflite/src/third_party/xla/third_party/tsl
		third_party/tflite/src/third_party/xla/xla/tsl/framework
		third_party/tflite/src/third_party/xla/xla/tsl/lib/random
		third_party/tflite/src/third_party/xla/xla/tsl/platform
		third_party/tflite/src/third_party/xla/xla/tsl/protobuf
		third_party/tflite/src/third_party/xla/xla/tsl/util
		third_party/typescript
		third_party/ukey2
		third_party/utf
		third_party/vulkan
		third_party/wayland
		third_party/webdriver
		third_party/webgpu-cts
		third_party/webrtc
		third_party/webrtc/common_audio/third_party/ooura
		third_party/webrtc/common_audio/third_party/spl_sqrt_floor
		third_party/webrtc/modules/third_party/fft
		third_party/webrtc/modules/third_party/g711
		third_party/webrtc/modules/third_party/g722
		third_party/widevine
		third_party/woff2
		third_party/wuffs
		third_party/x11proto
		third_party/xcbproto
		third_party/xnnpack
		third_party/zlib/google
		third_party/zxcvbn-cpp
		url/third_party/mozilla
		v8/third_party/inspector_protocol
		v8/third_party/rapidhash-v8
		v8/third_party/siphash
		v8/third_party/utf8-decoder
		v8/third_party/v8
		v8/third_party/valgrind

		# gyp -> gn leftovers
		third_party/speech-dispatcher
		third_party/usb_ids
		"${CHROMIUM_KEEPLIBS[@]}"
	)

	if use rar; then
		keeplibs+=( third_party/unrar )
	fi

	if use test; then
		keeplibs+=(
			third_party/breakpad/breakpad/src/processor
			third_party/fuzztest
			third_party/google_benchmark/src/include/benchmark
			third_party/google_benchmark/src/src
			third_party/test_fonts
			third_party/test_fonts/fontconfig
			third_party/test_fonts/test_fonts
		)
	fi

	# USE=system-*
	if ! use system-harfbuzz; then
		keeplibs+=( third_party/harfbuzz )
	fi

	keeplibs+=( third_party/icu )

	if ! use system-zstd; then
		keeplibs+=( third_party/zstd )
	fi

	# Arch-specific
	if use arm64 || use ppc64 ; then
		keeplibs+=( third_party/swiftshader/third_party/llvm-10.0 )
	fi
	if [[ ${#CHROMIUM_KEEPLIBS_DROP[@]} -gt 0 ]]; then
		local kl_kept=()
		for lib in "${keeplibs[@]}"; do
			has "${lib}" "${CHROMIUM_KEEPLIBS_DROP[@]}" || kl_kept+=( "${lib}" )
		done
		keeplibs=( "${kl_kept[@]}" )
	fi

	# Sanity check keeplibs, on major version bumps it is often necessary to update this list
	# and this enables us to hit them all at once.
	# There are some entries that need to be whitelisted (TODO: Why? The file is understandable, the rest seem odd)
	whitelist_libs=(
		net/third_party/quic
		third_party/devtools-frontend/src/front_end/third_party/additional_readme_paths.json
		third_party/libjingle
		third_party/mesa
		third_party/skia/third_party/vulkan
		third_party/vulkan
	)
	local not_found_libs=()
	for lib in "${keeplibs[@]}"; do
		if [[ ! -d "${lib}" ]] && ! has "${lib}" "${whitelist_libs[@]}"; then
			not_found_libs+=( "${lib}" )
		fi
	done

	if [[ ${#not_found_libs[@]} -gt 0 ]]; then
		eerror "The following \`keeplibs\` directories were not found in the source tree:"
		for lib in "${not_found_libs[@]}"; do
			eerror "  ${lib}"
		done
		die "Please update the ebuild."
	fi

	# Remove most bundled libraries. Some are still needed.
	einfo "Unbundling third-party libraries ..."
	build/linux/unbundle/remove_bundled_libraries.py "${keeplibs[@]}" --do-remove || die
}

# The compilers and flags of the regeneration steps (chromium_regenerate_gn, chromium_regenerate),
# set up in their scope with chromium_regen_env:
# - Chromium's compiler (${CC}, ${CXX}: clang, see pkg_setup) and flags as its build uses them
#   (chromium_filter_flags, and without those clang doesn't support), for the configure runs of
#   code Chromium's build compiles (libvpx, FFmpeg, libaom, dav1d, nasm, libwayland), which run
#   in a subshell with chromium_target_env;
# - the user's own compiler and flags (GCC, unless the user's configuration uses another), as
#   they were before pkg_setup and chromium_filter_flags, for everything else: the build tools
#   the steps make. Only for clang, without the flags it doesn't support.
# The flags are set up here for each phase, as the user's bashrc and env files set them again.
chromium_regen_env() {
	chromium_filter_flags
	strip-unsupported-flags
	chromium_target_vars=( CC="${CC}" CXX="${CXX}" CFLAGS="${CFLAGS}" CXXFLAGS="${CXXFLAGS}"
		CPPFLAGS="${CPPFLAGS}" LDFLAGS="${LDFLAGS}" )
	chromium_tool_env
}

# The user's own compiler and flags, for build tools (see chromium_regen_env), in the caller's
# scope.
chromium_tool_env() {
	CC=${CHROMIUM_TOOL_CC} CXX=${CHROMIUM_TOOL_CXX}
	CFLAGS=${CHROMIUM_TOOL_CFLAGS} CXXFLAGS=${CHROMIUM_TOOL_CXXFLAGS}
	CPPFLAGS=${CHROMIUM_TOOL_CPPFLAGS} LDFLAGS=${CHROMIUM_TOOL_LDFLAGS}
	if tc-is-clang; then
		strip-unsupported-flags
	fi
}

chromium_target_env() {
	export "${chromium_target_vars[@]}"
}

# A GN list of the given strings.
chromium_gn_list() {
	local a l=()
	for a in "$@"; do
		l+=( "\"${a//\"/\\\"}\"" )
	done
	local IFS=,
	echo "[${l[*]}]"
}

# The user's flags as Chromium's build uses them (USE=custom-cflags keeps them as they are).
chromium_filter_flags() {
	if use !custom-cflags; then
		replace-flags "-Os" "-O2"
		strip-flags
		# Debug info section overflows without component build
		# Prevent linker from running out of address space, bug #471810 .
		filter-flags "-g*"
		# 949123: Several multimedia components explicitly build with specific CFLAGS and
		# use runtime detection to enable optimisations; unfortunately any of our CFLAGS are suffixed
		# to the end of the command line, which causes build failures.
		# Since M150 `skia` will begin breaking for x86_64 due to compilation of `avx512` code paths;
		# we need to filter these for all arches.
		filter-flags "-march*" "-mtune*" "-mcpu*"

	fi

	# We don't use the same clang version as upstream, and with -Werror
	# we need to make sure that we don't get superfluous warnings.
	append-flags -Wno-unknown-warning-option
}

chromium_configure() {
	# Calling this here supports resumption via FEATURES=keepwork
	python_setup

	# 974899: sometimes people try to build with a non-Unicode locale and python gets very upset
	python_export_utf8_locale || die "Chromium builds require a UTF-8 locale."

	# Bug 491582.
	export TMPDIR="${WORKDIR}/temp"
	mkdir -p -m 755 "${TMPDIR}" || die

	# https://bugs.gentoo.org/654216
	addpredict /dev/dri/ #nowarn

	# Use system-provided libraries.
	# TODO: freetype -- remove sources (https://bugs.chromium.org/p/pdfium/issues/detail?id=733).
	# TODO: use_system_hunspell (upstream changes needed).
	# TODO: use_system_protobuf (bug #525560).
	# TODO: use_system_sqlite (http://crbug.com/22208).

	# libevent: https://bugs.gentoo.org/593458
	local gn_system_libraries=(
		flac
		fontconfig
		freetype
		# Need harfbuzz_from_pkgconfig target
		#harfbuzz-ng
		libjpeg
		libwebp
		libxml
		libxslt
		openh264
		zlib
	)

	if use system-zstd; then
		gn_system_libraries+=( zstd )
	fi

	# 161 moved minizip out of third_party/zlib (whose unbundling covered it) into
	# third_party/minizip, with its own unbundling shim: the system's (sys-libs/zlib[minizip]).
	if [[ -f build/linux/unbundle/minizip.gn ]]; then
		gn_system_libraries+=( minizip )
	fi

	build/linux/unbundle/replace_gn_files.py --system-libraries "${gn_system_libraries[@]}" ||
		die "Failed to replace GN files for system libraries"

	# TODO 131: The above call clobbers `enable_freetype = true` in the freetype gni file
	# drop the last line, then append the freetype line and a new curly brace to end the block
	local freetype_gni="build/config/freetype/freetype.gni"
	sed -i -e '$d' ${freetype_gni} || die
	echo "  enable_freetype = true" >> ${freetype_gni} || die
	echo "}" >> ${freetype_gni} || die

	chromium_filter_flags
	if tc-is-cross-compiler; then # can you cross-compile with the bundled toolchain?
			export BUILD_CXXFLAGS+=" -Wno-unknown-warning-option"
			export BUILD_CFLAGS+=" -Wno-unknown-warning-option"
	fi

	# Start building our GN options
	local myconf_gn=() # Tip: strings must be quoted, bools or numbers are fine

	if use !bundled-toolchain; then
		# We already forced the "correct" clang via pkg_setup

		if tc-is-cross-compiler; then
			CC="${CC} -target ${CHOST} --sysroot ${ESYSROOT}"
			CXX="${CXX} -target ${CHOST} --sysroot ${ESYSROOT}"
			BUILD_AR=${AR}
			BUILD_CC=${CC}
			BUILD_CXX=${CXX}
			BUILD_NM=${NM}
		fi

		# Make sure the build system will use the right tools, bug #340795.
		tc-export AR CC CXX NM

		strip-unsupported-flags
		append-ldflags -Wl,--undefined-version # https://bugs.gentoo.org/918897#c32

		myconf_gn+=(
			"is_clang=true"
			"clang_use_chrome_plugins=false"
			"use_clang_modules=false" # M141 enables this for the linux platform by default.
			'custom_toolchain="//build/toolchain/linux/unbundle:default"'
			# From M127 we need to provide a location for libclang and the clang resource dir so that bindgen can find them
			"bindgen_libclang_path=\"$(get_llvm_prefix)/$(get_libdir)\""
		)
		if [[ -n ${CHROMIUM_RUST_API_FROM_CPP} ]]; then
			# rs_bindings_from_cc gets bindgen's Clang arguments too, and parses C++ with
			# Chromium's libc++: an -I of Clang's builtin headers would come before libc++'s
			# (-isystem), and its <cstddef> fails. The resource directory itself instead, as
			# upstream passes it; rs_bindings_from_cc gets the one of its own Clang
			# (chromium-161-rust-api-from-cpp-clang-resource-dir.patch).
			myconf_gn+=(
				"bindgen_clang_resource_dir=\"${BROOT}/usr/lib/clang/${LLVM_SLOT}\""
				"rust_api_from_cpp_clang_resource_dir=\"${BROOT}/usr/lib/crubit/${CRUBIT_PV}/clang-resource-dir\""
			)
		else
			myconf_gn+=(
				"bindgen_clang_resource_dir=\"${EPREFIX}/usr/lib/clang/${LLVM_SLOT}/include\""
				"bindgen_extra_clang_args=[\"-I${EPREFIX}/usr/lib/clang/${LLVM_SLOT}/include\"]"
			)
		fi
		myconf_gn+=(
			"clang_base_path=\"${EPREFIX}/usr/lib/clang/${LLVM_SLOT}/\""
			"clang_version=\"${LLVM_SLOT}\""
			# M156: V8 parses its headers with libclang at build time (metagen);
			# upstream uses a prebuilt libclang, we use the system one.
			"v8_metagen_libclang_so=\"$(get_llvm_prefix -b)/$(get_libdir)/libclang.so\""
			"v8_metagen_libclang_bindings_dir=\"$(python_get_sitedir)\""
			"v8_metagen_clang_resource_dir=\"${BROOT}/usr/lib/clang/${LLVM_SLOT}\""
			"rust_bindgen_root=\"${EPREFIX}/usr/\""
			"rust_sysroot_absolute=\"$(get_rust_prefix)\""
			"rustc_version=\"${RUST_SLOT}\""
			# Crubit (cpp_api_from_rust); checked in pkg_setup.
			"rust_crubit_root=\"${BROOT}/usr/lib/crubit/${CRUBIT_PV}\""
		)
		if [[ ${#CHROMIUM_RUST_STDLIB_ADDED[@]} -gt 0 ]]; then
			myconf_gn+=( "added_rust_stdlib_libs=[$(printf '"%s",' "${CHROMIUM_RUST_STDLIB_ADDED[@]}")]" )
		fi
		# Upstream formats its generated headers with a bundled clang-format, which we remove.
		[[ -n ${CHROMIUM_UPSTREAM_CRUBIT} ]] ||
			myconf_gn+=( "rust_crubit_clang_format=\"$(get_llvm_prefix -b)/bin/clang-format\"" )

		# Currently disabled, runtime issues with mold
		#if tc-ld-is-mold; then
		#	myconf_gn+=(
		#		"use_mold=true"
		#		"use_lld=false"
		#		"linker_path=\"${EPREFIX}/usr/bin/mold\""
		#	)
		#else
		myconf_gn+=( "use_lld=true" )
		#fi

		if [[ ${LLVM_SLOT} -lt 23 ]]; then
			# Workaround for -fsanitize-ignore-for-ubsan-feature (added in LLVM 23)
			myconf_gn+=( 'clang_has_ubsan_feature_ignore=false' )
		fi

		if ! tc-is-cross-compiler; then
			myconf_gn+=( 'host_toolchain="//build/toolchain/linux/unbundle:default"' )
		else
			tc-export BUILD_{AR,CC,CXX,NM}
			myconf_gn+=(
				'host_toolchain="//build/toolchain/linux/unbundle:host"'
				'v8_snapshot_toolchain="//build/toolchain/linux/unbundle:host"'
				"host_pkg_config=\"$(tc-getBUILD_PKG_CONFIG)\""
				"pkg_config=\"$(tc-getPKG_CONFIG)\""
			)

			# setup cups-config, build system only uses --libs option
			if use cups; then
				mkdir "${T}/cups-config" || die
				cp "${ESYSROOT}/usr/bin/${CHOST}-cups-config" "${T}/cups-config/cups-config" || die
				export PATH="${PATH}:${T}/cups-config"
			fi

			# Don't inherit PKG_CONFIG_PATH from environment
			local -x PKG_CONFIG_PATH=
		fi

	fi # !bundled-toolchain

	local myarch
	myarch="$(tc-arch)"
	case ${myarch} in
		amd64)
			# Bug 530248, 544702, 546984, 853646.
			use !custom-cflags && filter-flags -mno-mmx -mno-sse2 -mno-ssse3 -mno-sse4.1 \
										-mno-avx -mno-avx2 -mno-fma -mno-fma4 -mno-xop -mno-sse4a
			myconf_gn+=( 'target_cpu="x64"' )
			;;
		arm64)
			myconf_gn+=( 'target_cpu="arm64"' )
			;;
		ppc64)
			myconf_gn+=( 'target_cpu="ppc64"' )
			;;
		*)
			die "Failed to determine target arch, got '${myarch}'."
			;;
	esac

	# Common options

	if use hardened; then
		myconf_gn+=(
			# Zero-initialise stack variables (official builds already do)
			"init_stack_vars=true"
			"init_stack_vars_zero=true"
			# V8's WebAssembly interpreter (DrumBrake), which the 0212 patch's
			# --wasm-jitless needs; without it, sites with JIT disabled get no
			# WebAssembly at all.
			"v8_enable_drumbrake=true"
		)
	fi

	myconf_gn+=(
		# Disable code formating of generated files
		"blink_enable_generated_code_formatting=false"
		# enable DCHECK with USE=debug only, increases chrome binary size by 30%, bug #811138.
		# DCHECK is fatal by default, make it configurable at runtime, #bug 807881.
		"dcheck_always_on=$(usex debug true false)"
		"dcheck_is_configurable=$(usex debug true false)"
		# Vulkan debugging aids, only loaded on request (Dawn's
		# --enable-dawn-backend-validation; ANGLE's --use-angle=vulkan-null): Khronos'
		# validation layer and mock driver, built from generated sources that are only
		# used then.
		"dawn_enable_vulkan_validation_layers=$(usex debug true false)"
		"angle_vulkan_mock_icd=$(usex debug true false)"
		# Chromium builds provided by Linux distros should disable the testing config
		"disable_fieldtrial_testing_config=true"
		# Generate the X11 protocol bindings from xcbproto's XML at build time, instead of
		# using the checked-in copies (ui/gfx/x/generated_protos/).
		"regenerate_x11_protos=true"
		# Custom patch: Enable building Chromium as individual channels (e.g. stable, beta, dev) that
		# use different profile directories, desktop entries, etc. This enables slotting the ebuild.
		"enable_channel_branding=true"
		# 131 began laying the groundwork for replacing freetype with
		# "Rust-based Fontations set of libraries plus Skia path rendering"
		# We now need to opt-in
		"enable_freetype=true"
		"enable_hangout_services_extension=$(usex hangouts true false)"
		# Don't need nocompile checks and GN crashes with our config (verify with modern GN)
		"enable_nocompile_tests=false"
		# pseudolocales are only used for testing
		"enable_pseudolocales=false"
		# Chrome Remote Desktop host (never built or installed here). Only stops GN from loading
		# remoting/, whose pkg-config probe made PipeWire a mandatory build dependency since M149;
		# chrome/chromedriver/chrome_sandbox are unchanged (identical ninja commands and inputs).
		"enable_remoting=false"
		# WebXR's immersive sessions (VR) on Linux need an OpenXR runtime; without USE=openxr,
		# neither OpenXR nor the XR device service is built (upstream builds both, but enables
		# OpenXR at runtime only on Windows).
		"enable_openxr=$(usex openxr true false)"
		"enable_vr=$(usex openxr true false)"
		# ESLint/Stylelint checks of WebUI sources (chromium-156-webui-lint-arg.patch): they don't
		# change the build output, and their npm packages are deleted in src_prepare.
		"enable_webui_lint=false"
		"enable_widevine=$(usex widevine true false)"
		# Disable fatal linker warnings, bug 506268.
		"fatal_linker_warnings=false"
		# Set up Google API keys, see http://www.chromium.org/developers/how-tos/api-keys
		# Note: these are for Gentoo use ONLY. For your own distribution,
		# please get your own set of keys. Feel free to contact chromium@gentoo.org for more info.
		# note: OAuth2 is patched in; check patchset for details.
		'google_api_key="AIzaSyDEAOvatFo0eTgsV_ZlEzx0ObmepsMzfAc"'
		# Component build isn't generally intended for use by end users. It's mostly useful
		# for development and debugging.
		"is_component_build=false"
		# GN needs explicit config for Debug/Release as opposed to inferring it from build directory.
		"is_debug=false"
		"is_official_build=$(usex official true false)"
		# Enable ozone wayland and/or headless support
		"ozone_auto_platforms=false"
		"ozone_platform_headless=true"
		# Enables building without non-free unRAR licence
		"safe_browsing_use_unrar=$(usex rar true false)"
		"thin_lto_enable_optimizations=${use_lto}"
		"treat_warnings_as_errors=false"
		# Use in-tree libc++ (buildtools/third_party/libc++ and buildtools/third_party/libc++abi)
		# instead of the system C++ library for C++ standard library support.
		# default: true, but let's be explicit (forced since 120 ; USE removed 127).
		"use_custom_libcxx=true"
		# Enable ozone wayland and/or headless support
		"use_ozone=true"
		# The sysroot is the oldest debian image that chromium supports, we don't need it
		"use_sysroot=false"
		# See dependency logic in third_party/BUILD.gn
		"use_system_harfbuzz=$(usex system-harfbuzz true false)"
		"use_thin_lto=${use_lto}"
		# use system go
		"tint_use_system_go=true"
	)
	# The kept build tree (CHROMIUM_BUILD_DIR): ninja also tracks the system headers (-MD).
	# Official builds scramble Mojo's message IDs with a salt, chrome/VERSION by default: it
	# changes in every bump, and with it every Mojo binding and what includes one. The tree
	# has its own random salt instead (deleting the file makes a new one).
	if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
		myconf_gn+=( "system_headers_in_deps=true" )
		if use official; then
			local salt="${CHROMIUM_BUILD_TREE}/build/mojom-message-id-salt"
			if [[ ! -s ${salt} ]]; then
				chromium_build_tree_addwrite
				( umask 077 && od -An -tx1 -N32 /dev/urandom | tr -d ' \n' > "${salt}.new" ) &&
					mv "${salt}.new" "${salt}" || die
			fi
			myconf_gn+=( "mojom_message_id_salt_path=\"${salt}\"" )
		fi
	fi

	if use bindist ; then
		myconf_gn+=(
			# If this is set to false Chromium won't be able to load any proprietary codecs
			# even if provided with an ffmpeg capable of h264/aac decoding
			"proprietary_codecs=true"
			'ffmpeg_branding="Chrome"'
			# build ffmpeg as an external component (libffmpeg.so) that we can remove / substitute
			"is_component_ffmpeg=true"
		)
	else
		myconf_gn+=(
			"proprietary_codecs=$(usex proprietary-codecs true false)"
			"ffmpeg_branding=\"$(usex proprietary-codecs Chrome Chromium)\""
		)
	fi

	if use headless; then
		myconf_gn+=(
			"enable_print_preview=false"
			"enable_remoting=false"
			'ozone_platform="headless"'
			"rtc_use_pipewire=false"
			"use_alsa=false"
			"use_cups=false"
			"use_gio=false"
			"use_glib=false"
			"use_gtk=false"
			"use_kerberos=false"
			"use_libpci=false"
			"use_pangocairo=false"
			"use_pulseaudio=false"
			"use_qt5=false"
			"use_qt6=false"
			"use_udev=false"
			"use_vaapi=false"
			"use_xkbcommon=false"
		)
	else
		myconf_gn+=(
			"gtk_version=$(usex gtk4 4 3)"
			# link pulseaudio directly (DT_NEEDED) instead of using dlopen.
			# helps with automated detection of ABI mismatches and prevents silent errors.
			"link_pulseaudio=$(usex pulseaudio true false)"
			"ozone_platform_wayland=$(usex wayland true false)"
			"ozone_platform_x11=$(usex X true false)"
			"ozone_platform=\"$(usex wayland wayland x11)\""
			"rtc_use_pipewire=$(usex screencast true false)"
			# As above - link directly instead of dlopening
			"rtc_link_pipewire=$(usex screencast true false)"
			"use_cups=$(usex cups true false)"
			"use_kerberos=$(usex kerberos true false)"
			"use_pulseaudio=$(usex pulseaudio true false)"
			"use_qt5=false"
			"use_system_libffi=$(usex wayland true false)"
			"use_system_minigbm=true"
			"use_vaapi=$(usex vaapi true false)"
			"use_xkbcommon=true"
		)
		if use qt6; then
			local cbuild_libdir
			cbuild_libdir="$(get_libdir)"
			if tc-is-cross-compiler; then
			# Hack to workaround get_libdir not being able to handle CBUILD, bug #794181
				cbuild_libdir="$($(tc-getBUILD_PKG_CONFIG) --keep-system-libs --libs-only-L libxslt)"
				cbuild_libdir="${cbuild_libdir:2}"
				cbuild_libdir="${cbuild_libdir/% }"
			fi
			myconf_gn+=(
				"use_qt6=true"
				"moc_qt6_path=\"${EPREFIX}/usr/${cbuild_libdir}/qt6/libexec\""
			)
		else
			myconf_gn+=( "use_qt6=false" )
		fi
	fi

	# Explicitly disable ICU data file support for headless builds.
	if use headless; then
		myconf_gn+=( "icu_use_data_file=false" )
	fi

	if use official; then
		# Allow building against system libraries in official builds
		sed -i 's/OFFICIAL_BUILD/GOOGLE_CHROME_BUILD/' \
			tools/generate_shim_headers/generate_shim_headers.py || die
		if use !ppc64; then
			myconf_gn+=( "is_cfi=${use_lto}" )
			# CFI also checks C++ casts (bad-cast); upstream only does this on
			# ChromeOS and Android.
			use hardened && myconf_gn+=( "use_cfi_cast=${use_lto}" )
		else
			myconf_gn+=( "is_cfi=false" ) # requires llvm-runtimes/compiler-rt-sanitizers[cfi]
		fi
		# Don't add symbols to build
		myconf_gn+=( "symbol_level=0" )
	fi

	if use pgo; then
		myconf_gn+=( "chrome_pgo_phase=${1}" )
		if [[ "$1" == "2" ]]; then
			myconf_gn+=( "pgo_data_path=${2}" )
		fi
	else
		myconf_gn+=( "chrome_pgo_phase=0" )
	fi

	# Odds and ends

	# V8 158 can use checked-in copies of some of its generated headers (src/gen/intl-wasm),
	# checking them against its generators' output: generate them instead.
	grep -q '^  v8_use_checked_in_generated_headers =' v8/BUILD.gn &&
		myconf_gn+=( "v8_use_checked_in_generated_headers=false" )

	# Disable external code space for V8 for ppc64. It is disabled for ppc64
	# by default, but cross-compiling on amd64 enables it again.
	if tc-is-cross-compiler && use ppc64; then
		myconf_gn+=( "v8_enable_external_code_space=false" )
	fi

	# Since we build from tarballs, we need to set the channel here so that it can be used in the build.
	export CHROME_VERSION_EXTRA="${SLOT%/*}"

	# The files GN reads that are regenerated (see chromium_regenerate_gn), once.
	if [[ ! -e ${WORKDIR}/.chromium-regenerated-gn ]]; then
		chromium_regenerate_gn
		touch "${WORKDIR}/.chromium-regenerated-gn" || die
	fi

	einfo "Configuring Chromium ..."
	# add a `-v` here if gn `hangs` to see which file it's getting stuck on.
	# GN's toolchain (build/toolchain/linux/unbundle) takes the compilers and flags from the
	# environment, also when ninja regenerates the build files during src_compile (after a
	# BUILD.gn changed). Save what is set up here for chromium_compile, so a regeneration
	# produces the same commands even if the src_compile environment differs.
	export -p | grep -E '^declare -x (AR|CC|CXX|CPP|NM|READELF|CFLAGS|CXXFLAGS|CPPFLAGS|LDFLAGS|BUILD_[A-Z_]+)=' \
		> "${WORKDIR}/gn-toolchain-environment" || die "Failed to save the toolchain environment"

	set -- gn gen --args="${myconf_gn[*]}${EXTRA_GN:+ ${EXTRA_GN}}" "${CHROMIUM_OUT}"
	echo "$@"
	"$@" || die "Failed to configure Chromium"

	# If ninja already used this build directory (e.g. configure re-run after an interrupted
	# compile), its log records older mtimes for build.ninja(.stamp); ninja >= 1.10 trusts those
	# over the files on disk and would regenerate the build files at the start of src_compile, in
	# src_compile's environment. gn gen only fixes that up itself (ninja -t restat) when given a
	# ninja executable and ninja_required_version >= 1.10, which Chromium's .gn does not declare.
	if [[ -f ${CHROMIUM_OUT}/.ninja_log ]]; then
		"${NINJA}" -C "${CHROMIUM_OUT}" -t restat build.ninja build.ninja.stamp ||
			ewarn "Could not update ninja's log; the next build may regenerate the build files"
	fi
}

chromium-llm_src_configure() {
	chromium_build_tree_addwrite
	chromium_configure $(usex pgo 1 0)
}

chromium_compile() {
	# The toolchain environment GN saw in src_configure, for regenerations (see chromium_configure).
	source "${WORKDIR}/gn-toolchain-environment" || die "Failed to restore the toolchain environment"

	# Final link uses lots of file descriptors.
	ulimit -n 2048

	# Calling this here supports resumption via FEATURES=keepwork
	python_setup

	# Don't inherit PYTHONPATH from environment, bug #789021, #812689
	local -x PYTHONPATH=

	# The other regenerated files (see chromium_regenerate), once.
	if [[ ! -e ${WORKDIR}/.chromium-regenerated ]]; then
		chromium_regenerate
		touch "${WORKDIR}/.chromium-regenerated" || die
	fi

	# protobuf's bootstrap files are checked in as protoc output: the C++ code of protoc's own
	# protos (descriptor, plugin and the feature protos: src/google/protobuf/*.pb.{h,cc}) and the
	# Python modules the build's scripts use (descriptor_pb2.py, plugin_pb2.py,
	# python_edition_defaults.py). Regenerate them with the protoc built from them, as Chromium's
	# third_party/protobuf/gen_extra_chromium_files.py does for most of them (the feature protos
	# the same way; the checked-in ones are from upstream's unpatched protoc, so they differ in
	# [[nodiscard]] and the inlining of Swap()). Then ninja rebuilds what changed.
	if [[ ! -e ${WORKDIR}/.protobuf-regenerated ]]; then
		local pb=third_party/protobuf pb_protoc=${CHROMIUM_OUT}/protoc pb_java="${WORKDIR}/protobuf-java"
		if tc-is-cross-compiler; then
			pb_protoc=${CHROMIUM_OUT}/host/protoc
		fi
		# With a kept build tree, the files protoc is built from first get the timestamps of their
		# last regenerated contents, so that the last build's protoc stays, if it regenerates them
		# unchanged; else again with protoc built from the checked-in files.
		local pb_boot=(
			"${pb}"/src/google/protobuf/{descriptor,cpp_features,cpp_file_options,json_enumvalue_options,compiler/plugin,compiler/java/java_features}.pb.{h,cc}
		)
		local chromium_build_tree_bootstrap=()
		if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
			chromium_build_tree_bootstrap=( "${pb_boot[@]}" )
			mkdir -p "${T}/protobuf-bootstrap" || die
			cp --parents "${pb_boot[@]}" "${T}/protobuf-bootstrap/" || die
		fi
		while :; do
			chromium_eninja -C "${CHROMIUM_OUT}" "${pb_protoc#"${CHROMIUM_OUT}"/}"
			einfo "Regenerating protobuf's bootstrap files ..."
			"${pb_protoc}" --proto_path="${pb}/src" --cpp_out=dllexport_decl=PROTOBUF_EXPORT:"${pb}/src" \
				"${pb}"/src/google/protobuf/{descriptor,cpp_features,cpp_file_options,json_enumvalue_options}.proto ||
				die "Failed to regenerate protobuf's descriptor protos"
			"${pb_protoc}" --proto_path="${pb}/src" --cpp_out=dllexport_decl=PROTOC_EXPORT:"${pb}/src" \
				"${pb}/src/google/protobuf/compiler/plugin.proto" || die "Failed to regenerate plugin.pb"
			# Compiled as google/protobuf/compiler/java/java_features.proto (upstream's Bazel rules).
			mkdir -p "${pb_java}/google/protobuf/compiler/java" || die
			cp "${pb}/java/core/src/main/resources/google/protobuf/java_features.proto" \
				"${pb_java}/google/protobuf/compiler/java/" || die
			"${pb_protoc}" --proto_path="${pb_java}" --proto_path="${pb}/src" \
				--cpp_out=dllexport_decl=PROTOC_EXPORT:"${pb}/src" \
				"${pb_java}/google/protobuf/compiler/java/java_features.proto" || die "Failed to regenerate java_features.pb"
			[[ -z ${chromium_build_tree_bootstrap[*]} ]] && break
			PYTHONPATH="${PORTAGE_PYTHONPATH:-${PORTAGE_PYM_PATH}}" "${PORTAGE_PYTHON:-python3}" -B \
				"${FILESDIR}/chromium-build-tree.py" same "${CHROMIUM_BUILD_TREE}/build" "${S}" "${pb_boot[@]}"
			case $? in
				0) break ;;
				3) ;;
				*) die "chromium-build-tree.py same failed" ;;
			esac
			einfo "They changed: again, with protoc built from the checked-in files ..."
			chromium_build_tree_bootstrap=()
			cp -r "${T}/protobuf-bootstrap/." . || die
		done
		# Regenerated: from here on, ordinary files (hashed and recorded by each settle).
		chromium_build_tree_bootstrap=()
		"${pb_protoc}" --proto_path="${pb}/src" --python_out="${pb}/python" \
			"${pb}"/src/google/protobuf/{descriptor,compiler/plugin}.proto || die "Failed to regenerate the _pb2 modules"
		# protoc was built from the checked-in files: what it generated may depend on them. The
		# protoc built from the regenerated ones must regenerate them unchanged. It then makes the
		# edition defaults.
		chromium_eninja -C "${CHROMIUM_OUT}" "${pb_protoc#"${CHROMIUM_OUT}"/}"
		einfo "Checking that the protoc built from them regenerates them unchanged ..."
		local pb_fp="${T}/protobuf-fixed-point" f
		mkdir -p "${pb_fp}"/{cpp,python} || die
		"${pb_protoc}" --proto_path="${pb}/src" --cpp_out=dllexport_decl=PROTOBUF_EXPORT:"${pb_fp}/cpp" \
			"${pb}"/src/google/protobuf/{descriptor,cpp_features,cpp_file_options,json_enumvalue_options}.proto ||
			die "Failed to regenerate protobuf's descriptor protos (check)"
		"${pb_protoc}" --proto_path="${pb}/src" --cpp_out=dllexport_decl=PROTOC_EXPORT:"${pb_fp}/cpp" \
			"${pb}/src/google/protobuf/compiler/plugin.proto" || die "Failed to regenerate plugin.pb (check)"
		"${pb_protoc}" --proto_path="${pb_java}" --proto_path="${pb}/src" \
			--cpp_out=dllexport_decl=PROTOC_EXPORT:"${pb_fp}/cpp" \
			"${pb_java}/google/protobuf/compiler/java/java_features.proto" || die "Failed to regenerate java_features.pb (check)"
		"${pb_protoc}" --proto_path="${pb}/src" --python_out="${pb_fp}/python" \
			"${pb}"/src/google/protobuf/{descriptor,compiler/plugin}.proto || die "Failed to regenerate the _pb2 modules (check)"
		for f in google/protobuf/{descriptor,cpp_features,cpp_file_options,json_enumvalue_options,compiler/plugin,compiler/java/java_features}.pb.{h,cc}; do
			cmp -s "${pb_fp}/cpp/${f}" "${pb}/src/${f}" || die "protobuf's ${f} isn't a fixed point: the protoc built from it regenerates it differently"
		done
		for f in google/protobuf/{descriptor,compiler/plugin}_pb2.py; do
			cmp -s "${pb_fp}/python/${f}" "${pb}/python/${f}" || die "protobuf's ${f} isn't a fixed point: the protoc built from the regenerated files regenerates it differently"
		done
		"${EPYTHON}" -B -c 'import sys; sys.path.insert(0, sys.argv[1]); import gen_extra_chromium_files as g; g.generate_python_edition_defaults(sys.argv[2])' \
			"${pb}" "${pb_protoc}" || die "Failed to regenerate python_edition_defaults.py"
		touch "${WORKDIR}/.protobuf-regenerated" || die
	fi

	# net's effective_tld_names.gperf is made from effective_tld_names.dat (the Public Suffix
	# List) by net/tools/tld_cleanup, which is built from the tree: build and run it first, ninja
	# then rebuilds what depends on it. Since 161 the build does that itself (a compiled_action),
	# and the tree has no copy.
	if _chromium_tld_gperf_checked_in && [[ ! -e ${WORKDIR}/.tld-regenerated ]]; then
		local net_tld=tld_cleanup
		tc-is-cross-compiler && net_tld=host/tld_cleanup
		chromium_eninja -C "${CHROMIUM_OUT}" "${net_tld}"
		einfo "Regenerating net's effective_tld_names.gperf ..."
		CR_SOURCE_ROOT="${S}" "${CHROMIUM_OUT}/${net_tld}" > "${T}/tld_cleanup.log" 2>&1 ||
			die "tld_cleanup failed (see ${T}/tld_cleanup.log)"
		touch "${WORKDIR}/.tld-regenerated" || die
	fi

	# FlatBuffers' C++ reflection header (flatc is built from it) and the FlatBuffers headers of
	# TensorFlow Lite and LiteRT are checked in: regenerate them with the flatc built from the
	# regenerated reflection header, with the options of upstream's rules (flatbuffers'
	# scripts/generate_code.py; TensorFlow's flatbuffer_cc_library defaults, and for the delegate
	# configuration its configuration_schema genrule, which makes the schema from the .proto),
	# keeping their license headers. Then build TensorFlow Lite's generators of the builtin op
	# lists (builtin_ops.h, builtin_ops_list.inc; their README) and run them with TensorFlow
	# Lite's and LiteRT's schemas: LiteRT copies the lists and doesn't have the generators.
	if [[ ! -e ${WORKDIR}/.flatbuffers-regenerated ]]; then
		local fb_flatc=${CHROMIUM_OUT}/flatc fb_gen="${WORKDIR}/flatbuffers-gen" fb_f fb_d fb_g
		local fb_tfl=third_party/tflite/src/tensorflow fb_lrt=third_party/litert/src/tflite
		if tc-is-cross-compiler; then
			fb_flatc=${CHROMIUM_OUT}/host/flatc
		fi
		chromium_eninja -C "${CHROMIUM_OUT}" "${fb_flatc#"${CHROMIUM_OUT}"/}"
		einfo "Regenerating FlatBuffers' reflection header ..."
		( cd third_party/flatbuffers/src/reflection &&
			"${S}/${fb_flatc}" --no-prefix -c --cpp-std c++0x -o ../include/flatbuffers reflection.fbs ) ||
			die "Failed to regenerate reflection_generated.h"
		chromium_eninja -C "${CHROMIUM_OUT}" "${fb_flatc#"${CHROMIUM_OUT}"/}"
		einfo "Regenerating TensorFlow Lite's and LiteRT's FlatBuffers headers ..."
		mkdir -p "${fb_gen}/litert/tensorflow/lite/schema" || die
		"${fb_flatc}" --proto -o "${fb_gen}" "${fb_tfl}/lite/acceleration/configuration/configuration.proto" &&
			sed -i 's/tflite\.proto/tflite/' "${fb_gen}/configuration.fbs" ||
			die "Failed to make configuration.fbs"
		for fb_f in "${fb_tfl}/compiler/mlir/lite/schema/schema" "${fb_tfl}/compiler/mlir/lite/schema/conversion_metadata" \
			"${fb_lrt}/converter/schema/schema" "${fb_tfl}/lite/acceleration/configuration/configuration"; do
			fb_g=( --no-union-value-namespacing --gen-object-api "${fb_f}.fbs" )
			if [[ ${fb_f##*/} == configuration ]]; then
				fb_g=( --no-union-value-namespacing --gen-object-api --gen-compare "${fb_gen}/configuration.fbs" )
			fi
			sed '/^=*\*\/$/q' "${WORKDIR}/upstream-generated/${fb_f}_generated.h" > "${fb_gen}/license.h" || die
			if grep -q "automatically generated" "${fb_gen}/license.h"; then
				die "No license header found in ${fb_f}_generated.h"
			fi
			"${fb_flatc}" -c -o "${fb_gen}" "${fb_g[@]}" &&
				cat "${fb_gen}/license.h" "${fb_gen}/${fb_f##*/}_generated.h" > "${fb_f}_generated.h" &&
				rm "${fb_gen}/${fb_f##*/}_generated.h" || die "Failed to regenerate ${fb_f}_generated.h"
		done
		# LiteRT's schema, where the generators include TensorFlow Lite's.
		echo '#include "tflite/converter/schema/schema_generated.h"' \
			> "${fb_gen}/litert/tensorflow/lite/schema/schema_generated.h" || die
		# Build tools: the user's compiler and flags (see chromium_regen_env).
		(
			chromium_tool_env
			for fb_g in builtin_ops_header builtin_ops_list; do
				for fb_d in tflite litert; do
					# shellcheck disable=SC2086
					$(tc-getBUILD_CXX) ${CXXFLAGS} ${CPPFLAGS} -std=c++17 \
						$([[ ${fb_d} == litert ]] && echo "-I${fb_gen}/litert -I${fb_lrt%/tflite}") \
						-I"${fb_tfl%/tensorflow}" -Ithird_party/flatbuffers/src/include ${LDFLAGS} \
						-o "${fb_gen}/${fb_g}-${fb_d}" "${fb_tfl}/lite/schema/${fb_g}/generate.cc" \
						"${fb_tfl}/lite/schema/${fb_g}/generator.cc" || die "Failed to build ${fb_g} (${fb_d})"
				done
			done
		) || die
		"${fb_gen}/builtin_ops_header-tflite" > "${fb_tfl}/lite/builtin_ops.h" &&
			"${fb_gen}/builtin_ops_list-tflite" > "${fb_tfl}/lite/kernels/builtin_ops_list.inc" &&
			"${fb_gen}/builtin_ops_header-litert" > "${fb_lrt}/builtin_ops.h" &&
			"${fb_gen}/builtin_ops_list-litert" > "${fb_lrt}/kernels/builtin_ops_list.inc" ||
			die "Failed to regenerate the builtin op lists"
		touch "${WORKDIR}/.flatbuffers-regenerated" || die
	fi

	# V8's static roots (src/roots/static-roots-intl-wasm.h, src/gen/intl-wasm/static-roots.h since
	# 158, and the values include/v8-internal.h
	# takes from them) are the read-only heap layout that a mksnapshot built with
	# v8_enable_static_roots_generation writes: build one in a second build directory with this
	# build's arguments plus that (V8's tools/dev/gen-static-roots.py), regenerate them with it
	# (files/chromium-v8-static-roots.py), then remove it. Only a comment's indentation differs.
	if [[ ! -e ${WORKDIR}/.v8-static-roots-regenerated ]]; then
		local v8_sr=${CHROMIUM_OUT%/*}/StaticRoots v8_mksnapshot=mksnapshot
		tc-is-cross-compiler && v8_mksnapshot=host/mksnapshot
		mkdir -p "${v8_sr}" || die
		{ cat "${CHROMIUM_OUT}"/args.gn && echo "v8_enable_static_roots = false" &&
			echo "v8_enable_static_roots_generation = true"; } > "${v8_sr}/args.gn" || die
		gn gen "${v8_sr}" > "${T}/v8-static-roots-gn.log" 2>&1 ||
			die "gn gen for V8's static roots failed (see ${T}/v8-static-roots-gn.log)"
		chromium_eninja -C "${v8_sr}" "${v8_mksnapshot}"
		einfo "Regenerating V8's static roots ..."
		"${EPYTHON}" -B "${FILESDIR}/chromium-v8-static-roots.py" v8 "${v8_sr}/${v8_mksnapshot}" ||
			die "Failed to regenerate V8's static roots"
		# A kept build tree keeps it for the next build.
		if [[ -z ${CHROMIUM_BUILD_TREE} ]]; then
			rm -r "${v8_sr}" || die
		fi
		touch "${WORKDIR}/.v8-static-roots-regenerated" || die
	fi

	# The skeletons of the top domains for the lookalike-URL check
	# (components/url_formatter/spoof_checks/top_domains/*.skeletons) are made from domains.list by
	# make_top_domain_skeletons, built from the tree with its ICU (skeletons depend on the ICU
	# version; see that directory's README.md): build and run it first, ninja then rebuilds the
	# trie made from them. The tool itself is built with the trie of the checked-in skeletons
	# (moved out by src_prepare): put them back for that only, and check that the tool rewrote
	# every one.
	if [[ ! -e ${WORKDIR}/.top-domains-regenerated ]]; then
		local td_tool=make_top_domain_skeletons td_dir=components/url_formatter/spoof_checks/top_domains
		local td_f td_stamp="${T}/top-domains-bootstrap"
		tc-is-cross-compiler && td_tool=host/make_top_domain_skeletons
		cp "${WORKDIR}/upstream-generated/${td_dir}"/*.skeletons "${td_dir}/" || die
		chromium_eninja -C "${CHROMIUM_OUT}" "${td_tool}"
		touch "${td_stamp}" || die
		einfo "Regenerating the top domains' skeletons ..."
		# (Chromium's tools take the sources to be two levels above them; not with build/.)
		CR_SOURCE_ROOT="${S}" "${CHROMIUM_OUT}/${td_tool}" > "${T}/top-domain-skeletons.log" 2>&1 ||
			die "make_top_domain_skeletons failed (see ${T}/top-domain-skeletons.log)"
		for td_f in "${td_dir}"/*.skeletons; do
			[[ ${td_f} -nt ${td_stamp} ]] || die "make_top_domain_skeletons didn't rewrite ${td_f}"
		done
		touch "${WORKDIR}/.top-domains-regenerated" || die
	fi

	# Build mksnapshot and pax-mark it.
	if use pax-kernel; then
		local x
		for x in mksnapshot v8_context_snapshot_generator code_cache_generator; do
			if tc-is-cross-compiler; then
				chromium_eninja -C "${CHROMIUM_OUT}" "host/${x}"
				pax-mark m "${CHROMIUM_OUT}/host/${x}"
			else
				chromium_eninja -C "${CHROMIUM_OUT}" "${x}"
				pax-mark m "${CHROMIUM_OUT}/${x}"
			fi
		done
	fi

	# Every regeneration step is done: a test harness can check them now (CHROMIUM_REGEN_CHECKPOINT).
	if [[ -n ${CHROMIUM_REGEN_CHECKPOINT} ]]; then
		addwrite "${CHROMIUM_REGEN_CHECKPOINT}"
		touch "${CHROMIUM_REGEN_CHECKPOINT}/regenerated" || die
		einfo "Waiting for ${CHROMIUM_REGEN_CHECKPOINT}/lock (CHROMIUM_REGEN_CHECKPOINT) ..."
		flock "${CHROMIUM_REGEN_CHECKPOINT}/lock" true || die "Failed to lock ${CHROMIUM_REGEN_CHECKPOINT}/lock"
	fi

	# Even though ninja autodetects number of CPUs, we respect
	# user's options, for debugging with -j 1 or any other reason.
	chromium_eninja -C "${CHROMIUM_OUT}" chrome chromedriver chrome_sandbox $(use test && echo "base_unittests")

	pax-mark m "${CHROMIUM_OUT}"/chrome

	# This codepath does minimal patching, so we're at the mercy of upstream
	# CFLAGS. This is fine - we're not intending to force this on users
	# and we do a lot of flag 'management' anyway.
	if use bundled-toolchain; then
		QA_FLAGS_IGNORED="
			usr/lib64/chromium-browser/chrome
			usr/lib64/chromium-browser/chrome-sandbox
			usr/lib64/chromium-browser/chromedriver
			usr/lib64/chromium-browser/chrome_crashpad_handler
			usr/lib64/chromium-browser/libEGL.so
			usr/lib64/chromium-browser/libGLESv2.so
			usr/lib64/chromium-browser/libVkICD_mock_icd.so
			usr/lib64/chromium-browser/libVkLayer_khronos_validation.so
			usr/lib64/chromium-browser/libqt6_shim.so
			usr/lib64/chromium-browser/libvk_swiftshader.so
			usr/lib64/chromium-browser/libvulkan.so.1
		"
	fi
}

# This function is called from virtx, and must always return so that Xvfb
# session isn't left running. If we return 1, virtx will call die().
chromium_profile() {
	einfo "Profiling for PGO"

	pushd "${WORKDIR}/chromium-profiler-"* >/dev/null || return 1

	# Remove old profdata in case profiling was interrupted.
	rm -rf "${1}" || return 1

	if ! "${EPYTHON}" ./chromium_profiler.py \
		--chrome-executable "${S}/${CHROMIUM_OUT}/chrome" \
		--chromedriver-executable "${S}/${CHROMIUM_OUT}/chromedriver.unstripped" \
		--add-arg no-sandbox --add-arg disable-dev-shm-usage \
		--profile-output "${1}"; then
		eerror "Profiling failed"
		return 1
	fi

	popd >/dev/null || return 1
}

chromium-llm_src_compile() {
	# The kept build tree: the toolchains its objects were built with (see pkg_setup).
	if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
		addwrite "${CHROMIUM_BUILD_TREE}"
		local tc_id
		tc_id=$(chromium_toolchain_id) || die
		if ! grep -qxF "${tc_id}" "${CHROMIUM_BUILD_TREE}/build/toolchains" 2>/dev/null; then
			echo "${tc_id}" >> "${CHROMIUM_BUILD_TREE}/build/toolchains" || die
		fi
	fi

	if use pgo; then
		local profdata

		profdata="${WORKDIR}/chromium.profdata"

		if [[ ! -e "${WORKDIR}/.pgo-profiled" ]]; then
			chromium_compile
			virtx chromium_profile "$profdata"

			touch "${WORKDIR}/.pgo-profiled" || die
		fi

		if [[ ! -e "${WORKDIR}/.pgo-phase-2-configured" ]]; then
			# Remove phase 1 output
			rm -r "${CHROMIUM_OUT}" || die

			chromium_configure 2 "$profdata"

			touch "${WORKDIR}/.pgo-phase-2-configured" || die
		fi

		if [[ ! -e "${WORKDIR}/.pgo-phase-2-compiled" ]]; then
			chromium_compile
			touch "${WORKDIR}/.pgo-phase-2-compiled" || die
		fi
	else
		chromium_compile
	fi

	# The build directory stays as ninja left it (a kept build tree's next build would otherwise
	# make chromedriver.unstripped and the locales again): chromedriver under its final name as a
	# hard link (the strip step is a no-op here), and the locales are pruned in a copy (in
	# src_install).
	ln -f "${CHROMIUM_OUT}"/chromedriver{.unstripped,} || die

	# Generate support files (desktop file, manpage, etc.) See: #684550 #706786 #968958
	${EPYTHON} "${FILESDIR}/generate-support-files.py" \
		--installdir "/usr/$(get_libdir)/chromium-browser" --outdir "${CHROMIUM_OUT}" \
		--channel "${SLOT%/*}" ||
			die "Failed to generate support files"
}

chromium-llm_src_test() {
	chromium_build_tree_addwrite
	# Tests may be flaky with usersandbox, and the test runner executes significantly faster without.
	# If you seem to be excluding too many tests for a particular milestone: comment them out, reboot, and
	# run the tests again. If that doesn't help, try FEATURES="-usersandbox" and send it because obviously the
	# chromium gods are not smiling upon you today. Do some runtime testing, obvs.
	local skip_tests=(
		# Wildcard exclusions (if all tests in a test suite are broken)
		'AlternateTestParams/PartitionAllocDeathTest.RepeatedAllocReturnNullDirect/*'
		'AlternateTestParams/PartitionAllocDeathTest.RepeatedReallocReturnNullDirect/*'
		'AlternateTestParams/PartitionAllocTest.*' # 200+ tests, >= 1 crashes entire test runner with usersandbox.
		'CheckExitCodeAfterSignalHandlerDeathTest.*'
		'CriticalProcessAndThreadSpotChecks/HangWatcherAnyCriticalThreadTests.*'
		'LazyThreadPoolTaskRunnerEnvironmentTest.*' # M142
		'ToolsSanityTest.BadVirtualCall*'
		# Since 151.0.7922.137
		'CheckDeathTest.*'
		'EnumSetDeathTest.*'
		'OptionalRefDeathTest.*'
		'RawRefDeathTest.*'
		'AlternateTestParams/PartitionAllocDeathTest.CheckTriggered*'
		'CallbackHelpersTest.*'
		'SafeRefTest.*'
		'SpanTest.*'
		'WeakValueTableTest.*'
		'PlatformSharedMemoryRegionTest.*'
		'RefCountedOverflowTest.*'
		'SingleThreadTaskRunnerCurrentDefaultHandleTest.*'
		'TestFutureDeathTest.*'
		'WeakPtrDeathTest.*'
		'SafeRefDeathTest.*'
		'LinkedListDeathTest.*'
		'BindDeathTest.*'
		'ReallocProtectedIteratorDeathTest.*'
		'PASpanTest.*'
		'BackupRefPtrTest.*'
		'All/Base64Test.Overflow*'
		'ValuesTest.*'
		'TaskEnvironmentTest.*'
		'CheckedObserverListTest.*'
		'MemoryConsumerRegistryTest.*'
		ProtectedMemoryDeathTest.FailsIfDefinedOutsideOfProtectMemoryRegion
		StructuredSharedMemoryDeathTest.DuplicateRegion
		CheckedContiguousIteratorDeathTest.OutOfBounds
		HeapArrayDeathTest.TakeFirstWithOverSize
		CallbackDeathTest.RunNullCallbackChecks
		ObserverListThreadSafeDeathTest.CrossThreadRemovalRestricted
		SequencedTaskRunnerCurrentDefaultHandleDeathTest.OverrideWithNull
		TestFutureWithoutTaskEnvironmentDeathTest.WaitShouldDcheckWithoutTaskEnvironment
		ScopedThreadPriorityDeathTest.NoRealTime
		ReallocProtectedIteratorDeathTest.StringReallocCrashes
		BarrierCallbackTest.ErrorToCallCallbackWithZeroCallbacks
		BarrierClosureTest.ChecksIfCalledForZeroClosures
		SupportsUserDataTest.ReentrantSetUserDataDuringRemoval
		TimeBase.AddSubInfinities
		LibcppHardeningTest.Assertions
		IDMapTest.RemovedValueHandling
		MultiMemoryConsumerTest.DuplicateInterventionsCheck
		PersistentMemoryAllocatorTest.DelayedAllocationTest
		SequenceCheckerTest.MoveOffSequenceBanned
		ThreadCheckerTest.MoveOffThreadBanned
		TokenType.TokenFromNullUnguessableToken
		ZipTest.CheckForIterationPastTheEnd
		MemoryConsumerTraitsTest.ActiveConsumerWithPassiveTraitsFails
		SingleThreadTaskRunnerMainThreadDefaultHandleTest.Basic

		# requires en-us locale
		SysStrings.SysNativeMBAndWide
		SysStrings.SysNativeMBToWide
		SysStrings.SysWideToNativeMB
		# Specific test cases
		CancelableEventTest.BothCancelFailureAndSucceedOccurUnderContention
		FilePathTest.FromUTF8Unsafe_And_AsUTF8Unsafe
		HistogramTesterTest.PumaTestUniqueSample
		ImmediateCrashTest.ExpectedOpcodeSequence # M150
		PathServiceTest.CheckedGetFailure
		PlatformThreadTest.CanChangeThreadType
		RawPtrTest.SetLookupUsesGetForComparison # M146 ; also broken for alpine in M144.
		RustLogIntegrationTest.CheckAllSeverity
		StackCanary.ChangingStackCanaryCrashesOnReturn
		StackTraceDeathTest.StackDumpSignalHandlerIsMallocFree
		TestLauncherTools.TruncateSnippetFocusedMatchesFatalMessagesTest
		ThreadPoolEnvironmentConfig.CanUseBackgroundPriorityForWorker
		DriveInfoTest.GetFileDriveInfo

	)
	local test_filter="-$(IFS=:; printf '%s' "${skip_tests[*]}")"
	# test-launcher-bot-mode enables parallelism and plain output
	# Check individual tests with --gtest_filter=<test you want> --single-process-tests
	CR_SOURCE_ROOT="${S}" "./${CHROMIUM_OUT}/base_unittests" --test-launcher-bot-mode \
		--test-launcher-jobs="$(get_makeopts_jobs)" \
		--gtest_filter="${test_filter}" || die "Tests failed!"
}

chromium-llm_src_install() {
	chromium_build_tree_addwrite
	local browser_suffix
	if [[ "${SLOT%/*}" != "stable" ]]; then
		browser_suffix="-${SLOT%/*}"
	else
		browser_suffix=""
	fi
	local CHROMIUM_HOME="/usr/$(get_libdir)/chromium-browser${browser_suffix}"
	exeinto "${CHROMIUM_HOME}"
	doexe "${CHROMIUM_OUT}"/chrome

	newexe "${CHROMIUM_OUT}"/chrome_sandbox chrome-sandbox
	fperms 4755 "${CHROMIUM_HOME}/chrome-sandbox"

	doexe "${CHROMIUM_OUT}"/chromedriver
	doexe "${CHROMIUM_OUT}"/chrome_crashpad_handler

	ozone_auto_session () {
		use X && use wayland && ! use headless && echo true || echo false
	}

	cat <<- EOF > "${D}${CHROMIUM_HOME}/chromium-launcher.sh" || die
		#!/bin/bash
		# Wrapper to launch slotted Chromium via the chromium-common launcher script.
		export CHROME_DESKTOP="chromium-browser${browser_suffix}.desktop"
		export CHROME_EXEC_NAME="chromium-browser${browser_suffix}"
		export CHROME_VERSION_EXTRA="${SLOT%/*}"
		export CHROME_WRAPPER="\$(readlink -f "\$0")"
		export OZONE_AUTO_SESSION=$(ozone_auto_session)

		exec /usr/libexec/chromium/chromium-launcher.sh "\$@"
	EOF

	chmod 755 "${D}${CHROMIUM_HOME}/chromium-launcher.sh" || die

	# It is important that we name the target "chromium-browser",
	# xdg-utils expect it; bug #355517.
	dosym "${CHROMIUM_HOME}/chromium-launcher.sh" /usr/bin/chromium-browser${browser_suffix}
	# keep the old symlink around for consistency
	dosym "${CHROMIUM_HOME}/chromium-launcher.sh" /usr/bin/chromium${browser_suffix}

	dosym "${CHROMIUM_HOME}/chromedriver" /usr/bin/chromedriver${browser_suffix}

	rm -rf "${T}/locales" || die
	cp -r "${CHROMIUM_OUT}"/locales "${T}/locales" || die
	rm -f "${T}"/locales/*.pak.info || die
	pushd "${T}/locales" > /dev/null || die
	chromium_remove_language_paks
	popd > /dev/null || die

	insinto "${CHROMIUM_HOME}"
	doins "${CHROMIUM_OUT}"/*.bin
	doins "${CHROMIUM_OUT}"/*.pak

	if use bindist; then
		# We built libffmpeg as a component library, but we can't distribute it
		# with proprietary codec support. Remove it and make a symlink to the requested
		# system library.
		rm -f "${CHROMIUM_OUT}"/libffmpeg.so \
			|| die "Failed to remove bundled libffmpeg.so (with proprietary codecs)"
		# symlink the libffmpeg.so from either ffmpeg-chromium or ffmpeg[chromium].
		einfo "Creating symlink to libffmpeg.so from $(usex ffmpeg-chromium ffmpeg-chromium ffmpeg[chromium])..."
		dosym ../chromium/libffmpeg.so$(usex ffmpeg-chromium .${PV%%\.*} "") \
			/usr/$(get_libdir)/chromium-browser/libffmpeg.so
	fi

	local test_libs=(
		"libimmediate_crash_test_helper.so"
		"libmalloc_wrapper.so"
		"libtest_shared_library.so"
		"libtest_trace_processor.so"
	)
	if use test; then
		local test_lib
		for test_lib in "${test_libs[@]}"; do
			rm -f "${CHROMIUM_OUT}/${test_lib}" || die "Failed to remove ${test_lib}"
		done
	fi

	(
		shopt -s nullglob
		local files=("${CHROMIUM_OUT}"/*.so "${CHROMIUM_OUT}"/*.so.[0-9])
		[[ ${#files[@]} -gt 0 ]] && doins "${files[@]}"
	)

	if ! use headless; then
		doins "${CHROMIUM_OUT}"/icudtl.dat
	fi

	doins -r "${T}/locales"
	doins -r "${CHROMIUM_OUT}"/MEIPreload

	# Install vk_swiftshader_icd.json; bug #827861
	doins "${CHROMIUM_OUT}"/vk_swiftshader_icd.json

	if [[ -d ${CHROMIUM_OUT}/swiftshader ]]; then
		insinto "${CHROMIUM_HOME}/swiftshader"
		doins "${CHROMIUM_OUT}"/swiftshader/*.so
	fi

	# Install icons
	local branding size
	for size in 16 24 32 48 64 128 256 ; do
		case ${size} in
			16|32) branding="chrome/app/theme/default_100_percent/chromium" ;;
				*) branding="chrome/app/theme/chromium" ;;
		esac
		newicon -s ${size} "${branding}/product_logo_${size}.png" \
			chromium-browser${browser_suffix}.png
	done

	# Install desktop entry
	domenu "${CHROMIUM_OUT}"/chromium-browser${browser_suffix}.desktop

	# Install GNOME default application entry (bug #303100).
	insinto /usr/share/gnome-control-center/default-apps
	doins "${CHROMIUM_OUT}"/chromium-browser${browser_suffix}.xml

	# Install AppStream metadata
	insinto /usr/share/metainfo
	doins "${CHROMIUM_OUT}"/chromium-browser${browser_suffix}.appdata.xml

	# Install manpage; bug #684550
	doman "${CHROMIUM_OUT}"/chromium-browser${browser_suffix}.1
	dosym chromium-browser${browser_suffix}.1 /usr/share/man/man1/chromium${browser_suffix}.1

	readme.gentoo_create_doc

	# The kept build tree's sources (its contents: src/ may be a mount point).
	local keep_src=${CHROMIUM_BUILD_DIR_KEEP_SRC}
	if [[ -z ${keep_src} ]]; then
		has keepwork ${FEATURES} && keep_src=1 || keep_src=0
	fi
	if [[ -n ${CHROMIUM_BUILD_TREE} ]]; then
		# Only needed until the build is checked (scripts/chromium-tests/verify-regenerated.py,
		# after src_compile).
		rm -rf "${CHROMIUM_BUILD_TREE:?}/upstream-generated" "${WORKDIR}/upstream-generated" || die
	fi
	if [[ -n ${CHROMIUM_BUILD_TREE} && ${keep_src} == 0 ]]; then
		einfo "Removing the sources from ${S} (CHROMIUM_BUILD_DIR_KEEP_SRC keeps them) ..."
		find "${S}" -mindepth 1 -maxdepth 1 -exec rm -rf {} + || die
	fi
}

chromium-llm_pkg_postrm() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}

chromium-llm_pkg_postinst() {
	xdg_icon_cache_update
	xdg_desktop_database_update
	readme.gentoo_print_elog

	if use !headless && [[ -z "${REPLACING_VERSIONS}" ]]; then
		if use vaapi; then
			elog "Hardware-accelerated video decoding configuration:"
			elog
			elog "Chromium supports multiple backends for hardware acceleration. To enable one,"
			elog "   Add to CHROMIUM_FLAGS in /etc/chromium/default:"
			elog
			elog "1. VA-API with OpenGL (recommended for most users):"
			elog "   --enable-features=AcceleratedVideoDecodeLinuxGL"
			elog "   VaapiVideoDecoder may need to be added as well, but try without first."
			elog
			if use wayland; then
				elog "2. Enhanced Wayland/EGL performance:"
				elog "   --enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoDecodeLinuxZeroCopyGL"
				elog
			fi
			if use X; then
				elog "$(usex wayland "3" "2"). VA-API with Vulkan:"
				elog "   --enable-features=VaapiVideoDecoder,VaapiIgnoreDriverChecks,Vulkan,DefaultANGLEVulkan,VulkanFromANGLE"
				elog
				if use wayland; then
					elog "   NOTE: Vulkan acceleration requires X11 and will not work under Wayland sessions."
					elog "   Use OpenGL-based acceleration instead when running under Wayland."
					elog
				fi
			fi
			elog "Additional options:"
			elog "  To enable hardware-accelerated encoding (if supported)"
			elog "  add 'AcceleratedVideoEncoder' to your feature list"
			elog "  VaapiIgnoreDriverChecks bypasses driver compatibility checks"
			elog "  (may be needed for newer/unsupported hardware)"
			elog
		else
			elog "This Chromium build was compiled without VA-API support, which provides"
			elog "hardware-accelerated video decoding."
		fi
		if use screencast; then
			elog "Screencast is disabled by default at runtime. Either enable it"
			elog "by navigating to chrome://flags/#enable-webrtc-pipewire-capturer"
			elog "inside Chromium or add --enable-features=WebRTCPipeWireCapturer"
			elog "to CHROMIUM_FLAGS in /etc/chromium/default."
		fi
		if use gtk4; then
			elog "Chromium prefers GTK3 over GTK4 at runtime. To override this"
			elog "behavior you need to pass --gtk-version=4, e.g. by adding it"
			elog "to CHROMIUM_FLAGS in /etc/chromium/default."
		fi
	fi

	if systemd_is_booted && ! [[ -f "/etc/machine-id" ]]; then
		ewarn "The lack of an '/etc/machine-id' file on this system booted with systemd"
		ewarn "indicates that the Gentoo handbook was not followed to completion."
		ewarn ""
		ewarn "Chromium is known to behave unpredictably with this system configuration;"
		ewarn "please complete the configuration of this system before logging any bugs."
	fi

	# Stable slot doesn't change profile directory, and it's vanishingly unlikely that users will downgrade from dev.
	if [[ -n "${REPLACING_VERSIONS}" ]]; then
		local replacing_non_slotted=false
		# there could be more than one PVR
		for version in ${REPLACING_VERSIONS}; do
			if ver_test "${version}" -le "145.0.7632.116"; then
				replacing_non_slotted=true
				break
			fi
		done
		if ${replacing_non_slotted}; then
			ewarn "This version of Chromium has replaced a non-slotted ebuild."
			if [[ ${SLOT%/*} != "stable" ]]; then
				ewarn "This channel has its own profile directory, so your existing profile will not be used."
				ewarn "To use your existing profile, either copy or move it to the new location."
				ewarn "See https://wiki.gentoo.org/wiki/Chromium#Profile_Directories for more information."
				ewarn ""
			fi
			ewarn "Any existing Progressive Web Apps (PWAs) will need to be reinstalled,"
			ewarn "or have the path in the desktop files updated to point to the new wrapper script."
		fi
	fi
}

fi

EXPORT_FUNCTIONS pkg_pretend pkg_setup src_unpack src_prepare src_configure src_compile src_test src_install pkg_postrm pkg_postinst
