# Copyright 2009-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# The build is in eclass/chromium-llm.eclass. This ebuild has what is particular to this
# version: upstream's pins (set before inherit: the eclass's global scope uses them), and
# the patches and fixes it applies.

GN_MIN_VER=0.2616
# gn 0.2658 and later reject these BUILD.gn files (see GN_BELOW_VER in the eclass).
GN_BELOW_VER=0.2658
# chromium-tools/get-chromium-toolchain-strings.py (or just use Chromicler)
# Node for M145+ should be 24.12.0 but that's not packaged in Gentoo yet. See #969145
TEST_FONT="9c07d19d9c5ee1ff94f717e6fb17e0c8c354e6f9"
BUNDLED_CLANG_VER="llvmorg-24-init-17044-gc3223914-1"
BUNDLED_RUST_VER="96a18bf5ffa2b24f9cf3d1c731a9eb121c1acad9-4"
NODE_VER="24.12.0"
GO_MIN_VER="1.25.0"
ESBUILD_VER="0.28.2"
# TypeScript 7 compiler (tsgo); third_party/typescript/linux-amd64/src/package.json
TSGO_VER="7.0.2"
# DevTools' build (front_end/core/i18n/collect-ui-strings.js) uses TypeScript's JavaScript API,
# from its own copy of TypeScript 6; its prebuilt lib/typescript.js is replaced by dev-lang/typescript's.
DEVTOOLS_TS_VER="6.0.2"
# Polymer (third_party/polymer/v3_0): its bundle, polymer_bundled.min.js, is rebuilt from source.
POLYMER_VER="3.5.0"
SHADYCSS_VER="1.9.1"
SHADYCSS_COMMIT="4e6ebea7f179d131a1a6c98e38b7d038d0543699" # tag v1.9.1, npm's gitHead for 1.9.1
# Rollup (@rollup/wasm-node) in third_party/node/node_modules, used for WebUI bundling, is
# replaced by dev-util/rollup (built from source). chromium-bidi bundles its own, newer copy
# (ROLLUP_BIDI_VER), which is replaced by the same one (see the eclass's src_prepare).
ROLLUP_VER="4.21.0"
ROLLUP_BIDI_VER="4.63.1"
# dev-util/cddlconv's slot: the version chromium-bidi's checked-in protocol types name.
CDDLCONV_VER="0.2.0"

# Each LLVM slot means its Rust releases (::gentoo's Rust ebuilds have one LLVM slot each); the
# build uses the newest one whose dev-util/crubit (tied to one Rust build) is installed.
LLVM_COMPAT=( 22 23 )
RUST_MIN_VER=1.98.1 # Oldest Rust with a dev-util/crubit build (rustc driver, tied to the Rust build)
# The dev-util/crubit this version needs: <Rust version>_p<CRUBIT_DATE>, the commit date of
# CRUBIT_REVISION in tools/rust/update_rust.py (each Crubit version has its own slot). BDEPEND
# names the one for RUST_MIN_VER, the only Rust that goes with LLVM_COMPAT.
CRUBIT_DATE="20261104"
PPC64_HASH="7aae8a84e327fc2078ce1625c9c70bfda77d626f"
COPIUM_COMMIT="8f644ae974c69af28134dd8b3b4ca4cf20bfe602"
# 159.0.8154.101, the 159 branch's newest tag, has no tarball: built from Google's lite tarball
# of 159.0.8154.58 (the newest 159 tarball) plus files/chromium-159.0.8154.58-to-159.0.8154.101.patch
# (see its header).
CHROMIUM_TARBALL_PV="159.0.8154.58"
# Inputs of ANGLE's code generators that the tarball lacks (files/chromium-angle-regen.py):
# Khronos' registries at ANGLE's (and, for Vulkan, Chromium's) DEPS revisions; perfect-hash,
# the version its built-in symbols generator is written for. Its Vulkan back-end's shaders are
# compiled with the system's glslang (dev-util/glslang; upstream's are from a 2020 glslang).
ANGLE_GL_REGISTRY_COMMIT=9cb90ca4902d588bef3c830fbb1da484893bd5fb
ANGLE_EGL_REGISTRY_COMMIT=7dea2ed79187cd13f76183c4b9100159b9e3e071
ANGLE_CL_DOCS_COMMIT=5b4ca15f0e5a5be87b56b99f652f728e05cab587
VULKAN_HEADERS_COMMIT=88487f687f3100ebe1d3559a8a34d971ee85b977
ANGLE_PERFECT_HASH_VER=0.2.1
# Inputs of ICU's generated files (files/chromium-icu-regen.sh): Unicode's release files for
# the Unicode version of the bundled ICU, and the generators from ICU's repository that its
# release (and Chromium's copy) leave out, at the release-78.2 tag.
ICU_UNICODE_VER="17.0.0"
ICU_TOOLS_COMMIT="f1b3db8ecd39d5b3a6eff4d5641b176c7f914dfb"
ICU_TOOLS_FILES="
	py/preparseucd.py
	c/genprops/bidipropsbuilder.cpp c/genprops/casepropsbuilder.cpp c/genprops/corepropsbuilder.cpp
	c/genprops/emojipropsbuilder.cpp c/genprops/genprops.cpp c/genprops/genprops.h
	c/genprops/layoutpropsbuilder.cpp c/genprops/namespropsbuilder.cpp c/genprops/pnamesbuilder.cpp
	c/genuca/collationbasedatabuilder.cpp c/genuca/collationbasedatabuilder.h c/genuca/genuca.cpp
"
# Unicode's plain-text data files come from unicode-org/unicodetools (byte-identical to
# unicode.org's): unicode.org's CDN gives a wrong total size for a range request (that of its
# compressed copy), so that a downloader using ranges (axel) saves a truncated file.
UNICODETOOLS_COMMIT="578f6c0516f5f268292ebda50b51848407a06478"
# The Go modules Dawn's BUILD.gn generator (tools/src/cmd/gen) imports, at the versions in
# its go.mod; served to Go from a local module proxy, checked against Dawn's go.sum.
DAWN_GO_MODULES="
	github.com/mzohreva/gographviz@v0.0.0-20180226085351-533f4a37d9c6
	github.com/tidwall/jsonc@v0.3.3
"
# Vulkan-Docs' header generator script, which Vulkan-Headers (third_party/vulkan-headers) doesn't
# ship (its registry has the rest), at the tag of the headers' version (v1.4.368).
VULKAN_DOCS_COMMIT="fa30d4e312e843193601be7cb926c7e25d9ec885"
# SwiftShader's Vulkan headers (third_party/swiftshader/include): its C headers come from the
# registry of Vulkan-Headers v1.4.355 (the video headers: v1.4.322's), made with Vulkan-Docs'
# genvk.py at the same tags, its C++ headers from Vulkan-Hpp v1.4.355's generator (with the
# tinyxml2 it pins).
SWS_VULKAN_HEADERS_COMMIT="6433e5c70bb9ec995f72d767934acaff8ef11ae3" # v1.4.355
SWS_VULKAN_DOCS_COMMIT="8bd7db8d668381b529b3a2065e65aacdcd244ee2" # v1.4.355
SWS_VIDEO_HEADERS_COMMIT="f69f0433bae0b30598380ef0420b9d2d02dbac4d" # v1.4.322
SWS_VIDEO_DOCS_COMMIT="6ecb205ac29c6c07186c500460c1d9b837993ec2" # v1.4.322
SWS_VULKAN_HPP_COMMIT="f6fa5c494ebd729129a4d674d9b08e5a14bb54a4" # v1.4.355
SWS_TINYXML2_COMMIT="ff61650517cc32d524689366f977716e73d4f924"
# SwiftShader's minimized LLVM for Subzero (third_party/llvm-subzero), on amd64: its TableGen'd
# files come from LLVM trunk r290449 (llvm-mirror's 759dd39, per SwiftShader's history).
SWS_LLVM_COMMIT="759dd39154f0bbf1adc87bf613c95f9564f64aa8"
# The Khronos registries the copies of Khronos' generated headers in ANGLE's include/ were
# generated from (158 removed third_party/khronos) (their registries' api/ copies at these commits):
# "repository:commit:directory:registry:destination:headers", headers as genheaders.py names
# them, "=path" where the copy is elsewhere under the destination.
KHRONOS_HEADERS="
	OpenGL-Registry:9cb90ca4902d588bef3c830fbb1da484893bd5fb:xml:gl.xml:third_party/angle/include:../api/GLES2/gl2.h,../api/GLES2/gl2ext.h,../api/GLES3/gl3.h,../api/GLES3/gl31.h,../api/GLES3/gl32.h
	OpenGL-Registry:08549e96bd581527e38b492e92f6fbdb965b5d77:xml:glx.xml:third_party/angle/include:../api/GL/glxext.h=GLX/glxext.h
	OpenGL-Registry:89acc93eaa6acd97159fb069e66acb92f12d7b87:xml:wgl.xml:third_party/angle/include:../api/GL/wgl.h=WGL/wgl.h
	EGL-Registry:2e25852c8c92fcd67f66844ae780323155a32d7c:api:egl.xml:third_party/angle/include:EGL/egl.h,EGL/eglext.h
"
# OpenXR's code generators, which the OpenXR SDK in third_party/openxr leaves out (they are in
# OpenXR-SDK-Source), at the SDK's release.
OPENXR_VER="1.1.53"

# The generators of pdfium's OpenJPEG and libtiff tables, which pdfium doesn't bundle, at the
# revisions in their README.pdfium (see the eclass's src_prepare). Since 158 their upstream
# sources are in a src/ subdirectory.
CHROMIUM_PDFIUM_SRC_SUBDIR=src
PDFIUM_OPENJPEG_COMMIT="6c4a29b00211eb0430fa0e5e890f1ce5c80f409f"
PDFIUM_LIBTIFF_COMMIT="d01a94be176f5f6a87f7ee1c0b32e65416aa2b4d"

# The sources of the CDDL chromium-bidi makes its protocol types from (its
# tools/update_bidi_types.py): the specs' sources at the commits current when
# its checked-in types were last regenerated, and the extraction script of the
# WebDriver BiDi spec. Repository, commit, files (see the eclass's src_prepare).
CHROMIUM_BIDI_SPECS="
	w3c/webdriver-bidi:ff4f83dfae2c8c51482acd503c50fb5abfac2cca:index.bs,scripts/cddl/generate.js,scripts/cddl/utils.js
	w3c/permissions:0051a836a92c4f8e37d016f261bbbed5b6312b96:index.html
	WebBluetoothCG/web-bluetooth:2e451c162f6a3f2277f86104223de4630710506e:index.bs
	WICG/nav-speculation:55f0c9565659d4af2fda2cb93060c17a04feb7fd:prefetch.bs
	WICG/ua-client-hints:6cf1025597fe4ee96063f32e94442613a7fa77f9:index.bs
	w3c-fedid/digital-credentials:b31343b4890a39ad3aa6d2bf066db1069458da4f:index.html
	WICG/autofill-event:ddcf69cabfd980a21df118ed19e933bf5bb9f7bf:index.bs
"

# The Go module Skia's GL interface generator (tools/ganesh/gl/interface) imports, at the version in
# its go.mod; served to Go from a local module proxy, checked against Skia's go.sum.
SKIA_GO_MODULES="github.com/flynn/json5@v0.0.0-20160717195620-7620272ed633"

# Wuffs' sources at the commit that generated the release/c/wuffs-v0.3.c Chromium vendors
# ("wuffs gen -version=0.3.6", v0.3 branch: tag v0.3.6; third_party/wuffs/src/sync.txt), for its
# generator.
WUFFS_COMMIT="b69ebf4606d8dbf2a67accf6ca2ce88434c5062a"
WUFFS_RELEASE_VER="0.3.6"

# simdutf's sources at the release Chromium's amalgamation (third_party/simdutf) was made from
# (7.7.0; its README.chromium names an older revision), for singleheader/amalgamate.py.
SIMDUTF_COMMIT="94fb52ea0219cb37092d8ae294b4702bacf5d8df"

# The Unicode data RE2's table generators read (re2/unicode.py: _UNICODE_DIR), at its version.
RE2_UNICODE_VER="15.1.0"

# The script that generates Jinja's _identifier.py, at the release Chromium bundles (3.1.2).
JINJA_COMMIT="b08cd4bc64bb980df86ed2876978ae5735572280"

# The inputs of bundled HarfBuzz's table generators (src/gen-*.py; used without
# USE=system-harfbuzz): Unicode's data at the version they name, and packTab, which they use.
# Unicode 18.0.0's zipped UCD isn't published (yet): the UCD files they read, one by one.
HB_UNICODE_VER="18.0.0"
HB_UCD_FILES="ArabicShaping Blocks DerivedCoreProperties IndicPositionalCategory IndicSyllabicCategory
	Scripts UnicodeData emoji/emoji-data"
HB_PACKTAB_VER="1.9.0"

# Selenium's sources at the revision chromedriver's atoms (third_party/selenium-atoms) are built
# from (its README.chromium), for building them without Closure Compiler (see the eclass's src_prepare).
SELENIUM_COMMIT="c0b8ff6451419542dcecc53c922e1a79e4dc3940"

# 159's tools/crates/gnrt is 158's.
CHROMIUM_GNRT_SLOT=158

# ICU4X's baked data (third_party/rust/icu4x_data, see the eclass's chromium_regen_icu4x_data):
# the sources the tags of icu4x_datagen's icu_provider_source (2.4.0) name.
ICU4X_DATAGEN_CLDR_VER="49.0.0"
ICU4X_DATAGEN_ICUEXPORT_VER="79.1rc"
ICU4X_DATAGEN_UNICODE_VER="18.0.0"
ICU4X_DATAGEN_TZDB_VER="2026e"
ICU4X_DATAGEN_LSTM_VER="v0.1.0"


inherit chromium-llm

DESCRIPTION="Open-source version of Google Chrome web browser"
HOMEPAGE="https://www.chromium.org/"

# https://gitweb.gentoo.org/proj/chromium-tools.git/tree/get-chromium-licences.py @ 155.0.8059.40
# (newest SPDX data available for M156 at the time), merged with the previous list.
LICENSE="Apache-2.0 Apache-2.0-with-LLVM-exceptions BSD BSD-2 Base64 Boost-1.0 CC-BY-3.0 CC-BY-4.0 Clear-BSD FFT2D FTL"
LICENSE+=" IJG ISC LGPL-2 LGPL-2.1 MIT MPL-1.1 MPL-2.0 Ms-PL Old-MIT PSF-2 SGI-B-2.0 SSLeay SunSoft Unicode-3.0"
LICENSE+=" Unicode-DFS-2015 Unlicense UoI-NCSA ZLIB libtiff openssl"
LICENSE+=" rar? ( unRAR )"

# Sub-slot "fixes": upstream changes from after Google's release (the branch's and carried fixes).
# Masking www-client/chromium:stable/fixes keeps only the builds of Google's releases in this slot.
SLOT="stable/fixes"
KEYWORDS="~amd64 ~arm64"

# The 159 branch's changes after the 159.0.8154.101 tag, up to #2815 (see its header), and the
# carried fixes 159 hasn't merged (all in 160): LinearTimingFunction::Range() with inverted bounds
# and clip-path linear() easing (crbug 568408119), native paint worklet keyframe resolution on
# dirty layout trees (crbug 587057770), timing functions with extreme and non-finite values (crbug
# 587542721), the composebox query controller's re-entrant destruction (b:590930512),
# ResponseBodyLoader's buffer handling (crbug 590363717; on main only), V8 Maglev's root-constant
# checks of constant inputs (crbug 590772715; in V8's 16.0 branch), Autofill AI's cached encrypted
# SPII outliving its TTL (crbug 548257908; merged to 160), cc's impl-only animation events
# re-entering keyframe model iteration (crbug 513791322; merged to 160; with its prerequisite, the
# paint worklet stale value fix, crbug 581870108), display locks keeping a top-layer descendant's
# layout objects (crbug 590200886; merged to 160; backported), WebUI searchbox handlers accepting
# tab IDs from other profiles (crbugs 566858934, 579564006; merged to 160),
# WebContentsModalDialogManager re-entered while iterating its dialogs (crbug 590077499; merged to
# 160), the composebox query controller's destructor allowing observer re-entrancy (b:590930512;
# merged to 160), WebUI searchbox handlers destroyed by navigating their own tab (b:580286718 and
# related; merged to 160), the new tab page's application locale reads (crbug 407832571; merged to
# 160), XRFrameProvider's frame timer outliving the provider (crbug 586643181; merged to 160),
# grid fragmentation skipping or restarting items (crbugs 591950869, 591885441; merged to 160),
# the Drive picker's invisible file name characters (crbug 587115071), WebUI omnibox popups
# attaching to their window in several places (crbug 578985321; merged to 160), popup adoption
# across profiles (crbug 578985321; merged to 160), background tabs' stale page context
# eligibility (crbug 590094780; merged to 160), the tab picker's recent tab label (crbug
# 591951430; merged to 160), the queued OpenUrlAsync() navigations owned by the tab (merged to
# 160), InputStateModel's duplicated notify and rebuild calls (crbugs 591866023 and 587465818;
# merged to 160), contextual tasks' tab context lost on title mismatches (crbug 586546098; merged
# to 160), TurboFan's ReduceJSToObject() widening the receiver type (crbug 592586831; in V8's 16.0
# branch), view transitions kept by the old document after SkipTransition() moved their element to
# another document (crbug 591887568; merged to 160), ORB stripping the headers of blocked
# responses in place, shared with cached signed exchanges (crbug 584002294; merged to 160), the
# contextual searchbox using a session destroyed by its own lookup after a tab context fetch
# (crbug 590484048; merged to 160), the PDF viewer accepting scripting messages from other origins
# (crbug 589392173; merged to 160), the PDF plugin client updating Blink's selection and text
# input synchronously from plugin callbacks (crbug 585383535; merged to 160), the load event
# firing synchronously inside ResourceFetcher::StartLoad() (crbug 590435432; merged to 160),
# IntersectionObserver computing stale entries of targets moved to another frame (crbug 589824264;
# merged to 160), the native web contents modal dialog manager used after a re-entrant close
# (crbug 590071831; merged to 160), same-document history navigations sending a frame entry's
# state to a RenderFrameHost of another site (crbugs 584893933, 586072209; merged to 160), content
# settings observers notified twice after the first call destroyed them (crbug 591887565; merged
# to 160), Dawn splitting oversized depth/stencil buffer copies into per-row sub-copies (crbug
# 590159189; in Dawn's 160 branch; backported), Dawn's Stencil8 texture-to-buffer blit ORing
# copied bytes into the buffer's old contents (crbug 590159189; in Dawn's 160 branch), TextTracks
# left registered with a media element's old document's StyleEngine after removal or adoption
# (crbug 591253717; merged to 160; backported), Turboshaft's graph builder taking Phi inputs and
# frame states from blocks that ended early (crbug 592581501; in V8's 16.0 branch; backported),
# the Lens Overlay saving screenshot crops on request of its WebUI although the option is
# unshipped (crbug 588526935; removed in 160; own fix), scroll offset clamping freeing its static
# list while iterating it when an SVG image's layout runs a nested clamp scope (crbug 589094220;
# merged to 160; backported), DownloadRequestLimiter's tab states and limiter freed by re-entrant
# calls while still in use (crbug 590484045; merged to 160; backported), caret positions anchored
# on pseudo-elements, which handed a live ::view-transition pseudo-element to page script (crbug
# 589701327; merged to 160), speculation rules updating candidates on a dirty tree, where slot
# assignment could change the pending links being iterated (crbugs 567651964, 589816930; merged to
# 160), speculation rules walking display-locked roots after a forced update that left style dirty
# (crbug 567651964; merged to 160), permission decisions using a requesting RenderFrameHost that
# the tab update had destroyed (crbug 592817720; merged to 160),
# PermissionServiceImpl::RevokePermission() using the service after observers destroyed it (crbug
# 592817718; merged to 160), and the GPU process's passthrough decoder attaching read-only
# SharedImages to framebuffers and pixel local storage (crbug 586662561; merged to 160).
CHROMIUM_FIXES=(
	chromium-159.0.8154.101-branch-fixes.patch
	chromium-159-clip-path-linear-easing.patch
	chromium-159-npw-dirty-layout-tree.patch
	chromium-159-linear-timing-extreme-values.patch
	chromium-159-composebox-controller-reentrancy.patch
	chromium-159-response-body-loader-buffer-hardening.patch
	chromium-159-v8-maglev-root-constant-fold.patch
	chromium-159-autofill-ai-encrypted-spii-eviction.patch
	chromium-159-npw-stale-inactive-effect-value.patch
	chromium-159-cc-impl-only-event-reentrancy.patch
	chromium-159-display-lock-top-layer-detach.patch
	chromium-159-searchbox-tab-ids-same-profile.patch
	chromium-159-web-modal-dialog-reconcile.patch
	chromium-159-composebox-controller-dtor-notify.patch
	chromium-159-searchbox-post-own-tab-navigations.patch
	chromium-159-ntp-application-locale-storage.patch
	chromium-159-xr-frame-provider-heap-timer.patch
	chromium-159-grid-fragmentation-item-tracking.patch
	chromium-159-drive-picker-invisible-file-name-chars.patch
	chromium-159-omnibox-popup-attach-to-window.patch
	chromium-159-omnibox-popup-adopt-same-profile.patch
	chromium-159-page-context-eligibility-live.patch
	chromium-159-tab-picker-no-recent-tab-label.patch
	chromium-159-searchbox-open-url-async-owned-by-tab.patch
	chromium-159-input-state-model-dedupe-notify.patch
	chromium-159-contextual-tab-context-title-mismatch.patch
	chromium-159-v8-js-to-object-type-guard.patch
	chromium-159-view-transition-owning-document-after-skip.patch
	chromium-159-orb-blocked-headers-no-in-place-mutation.patch
	chromium-159-contextual-searchbox-tab-context-session-swap.patch
	chromium-159-pdf-scripting-message-sender-origin.patch
	chromium-159-pdf-plugin-client-defer-blink-updates.patch
	chromium-159-resource-fetcher-start-load-no-sync-complete.patch
	chromium-159-intersection-observer-prune-stale-entries.patch
	chromium-159-web-contents-modal-dialog-manager-views-reentrancy.patch
	chromium-159-history-navigation-check-rfh.patch
	chromium-159-content-settings-observer-single-call.patch
	chromium-159-dawn-depth-stencil-oversized-copies.patch
	chromium-159-dawn-stencil8-blit-mask.patch
	chromium-159-text-track-style-engine-registration.patch
	chromium-159-v8-turboshaft-graph-builder-emitted-control.patch
	chromium-159-lens-overlay-save-as-image-noop.patch
	chromium-159-delay-scroll-offset-clamp-per-frame-view.patch
	chromium-159-download-request-limiter-lifecycle.patch
	chromium-159-caret-position-skip-pseudo-elements.patch
	chromium-159-speculation-rules-defer-dirty-style-update.patch
	chromium-159-speculation-rules-skip-dirty-force-update-walk.patch
	chromium-159-permission-context-rfh-after-tab-update.patch
	chromium-159-permission-service-revoke-weak-this.patch
	chromium-159-gpu-shared-image-pls-write-usage.patch
)

# The overlay's patches, after the Gentoo patchset's common ones.
CHROMIUM_PATCHES=(
	# Chromium must not download executable code at runtime (other than
	# what web pages themselves load): Widevine CDM, Screen AI, SODA,
	# TranslateKit, the WASM TTS engine, component-extension JS updates
	# and the remote DevTools front-end.
	chromium-158-no-runtime-executable-downloads.patch
	chromium-157-v8-metagen-resource-dir.patch
	# V8's keyword table generator, for the system gperf (see the eclass's src_prepare).
	chromium-156-v8-keywords-gperf.patch
	# OpenXR includes <vulkan/vulkan.h> without depending on Chromium's Vulkan headers.
	chromium-156-openxr-vulkan-headers.patch
	# GN arg enable_webui_lint, to skip the ESLint/Stylelint checks (see the eclass).
	chromium-156-webui-lint-arg.patch
	# DevTools' Puppeteer without api-extractor's type declaration rollups (see the eclass).
	chromium-156-devtools-puppeteer-no-type-rollups.patch
	# ts-proto's protoc plugin comes from dev-util/chromium-node-modules (see the eclass).
	chromium-156-ts-proto-from-source.patch
	# Skia's AVX-512 kernels stay AVX-512 when CFLAGS contain -march.
	chromium-156-skia-avx512-feature-flags.patch
	# Deterministic output for DevTools' NativeFunctions.ts generator (see the eclass).
	chromium-156-devtools-natives-sorted.patch
	# GN arg angle_vulkan_mock_icd (see the eclass's chromium_configure).
	chromium-156-angle-mock-icd-arg.patch
	# "Restore pages?" only while the last session's crash is pending (see the patch).
	chromium-156-crash-bubble-once.patch
	# The Glic extension (Google pages can message it) only with Glic itself (see the patch).
	chromium-157-glic-extension-needs-glic.patch
	# BoringSSL's generators, run offline from the tarball (see the eclass).
	chromium-156-boringssl-pregenerate-offline.patch
	# A reproducible header for ICU's generated rbbirpt.h (see the eclass).
	chromium-156-icu-rbbicst-header.patch
	# //third_party/zstd:headers for USE=system-zstd (see the patch).
	chromium-159-unbundle-zstd-headers.patch
	# Manifest V2 extensions with --disable-features=ExtensionManifestV2Disabled (see the patch,
	# and doc/chromium.md).
	chromium-157-manifest-v2-features.patch
	# v8.h without V8's version macros: a new V8 patch level rebuilds only what uses them (see
	# the patch, and the eclass's src_prepare).
	chromium-158-v8-h-without-version.patch
)

# Copium's patches (with the system toolchain).
CHROMIUM_COPIUM_PATCHES=(
	cr145-iwyu-dev_t.patch
	cr148-rust-1.95-bytemuck.patch
	cr152-unbundle-minizip-undo-unicode.patch
	cr152-unbundle-opus-devtools.patch
	cr153-unbundle-opus-iamf.patch
	cr156-unbundle-icu-remoting.patch
)

# 158 supports a system Crubit (dev-util/crubit, rust_crubit_root) with the prebuilt system
# Rust stdlib itself: no Crubit patch.
CHROMIUM_UPSTREAM_CRUBIT=1
# 158's list of the prebuilt stdlib's crates follows its newer Rust; Rust 1.98's std still links
# these.
CHROMIUM_RUST_STDLIB_ADDED=( addr2line adler2 gimli miniz_oxide )

# With USE=hardened.
CHROMIUM_HARDENED_PATCHES=(
	# Seccomp-BPF: no writable+executable memory in sandboxed processes that
	# don't need a JIT; renderers and V8-running service processes keep it
	# unless V8 runs jitless (JavaScript JIT disabled for the site) (from
	# Hexavalent / Vanadium; see the patch headers). Plus V8's WebAssembly
	# interpreter for sites with JIT disabled.
	chromium-156-hardened-0178-seccomp-restrict-dynamic-code.patch
	chromium-156-hardened-0183-seccomp-restrict-dynamic-code-support.patch
	chromium-156-hardened-0212-wasm-interpreter-without-jit.patch
	# Page info bubble toggles for the JavaScript JIT and optimizer site
	# settings (JIT off makes the above apply to that site).
	chromium-156-hardened-page-info-jsjit.patch
	chromium-156-hardened-page-info-jsopti.patch
	# -fstack-protector-strong instead of -fstack-protector
	chromium-156-hardened-stack-protector-strong.patch
	# From Vanadium, unchanged: component updates only over HTTPS; strict
	# origin isolation and origin-keyed processes; Local Network Access
	# checks for WebRTC; Certificate Transparency enforcement, using the
	# log list from the PKI Metadata component.
	chromium-156-hardened-vanadium-0120-require-https-component-updates.patch
	chromium-156-hardened-vanadium-0127-strict-origin-isolation.patch
	chromium-156-hardened-vanadium-0244-certificate-transparency.patch
	chromium-156-hardened-vanadium-0245-local-network-access-checks.patch
	chromium-156-hardened-vanadium-0250-origin-keyed-processes.patch
	# From Vanadium, unchanged: Safe Browsing off by default (it can be turned
	# on in settings; SCT auditing for CT follows it), and no opt-in offer
	# for Safe Browsing extended reporting.
	chromium-156-hardened-vanadium-0086-no-safe-browsing-reporting-opt-in.patch
	chromium-156-hardened-vanadium-0087-safe-browsing-off-by-default.patch
)

# Bundled sources kept besides the eclass's list.
CHROMIUM_KEEPLIBS=(
	# 159 renamed ANGLE's libXNVCtrl.
	third_party/angle/src/third_party/libxnvctrl
	third_party/oak/src/oak_session/tls
	# OpenH264 in Rust (159's media_use_rust_openh264, with proprietary_codecs).
	third_party/openh264rs
	third_party/safeint
	third_party/sframe
)
# 158 removed the schema of this extension API TypeScript declaration (ChromeOS' wallpaper API):
# kept as source.
CHROMIUM_TS_DEFINITIONS_KEPT=(
	tools/typescript/definitions/wallpaper.d.ts
)
# Those of the eclass's list that 159 no longer has.
CHROMIUM_KEEPLIBS_DROP=(
	third_party/angle/src/third_party/libXNVCtrl
	third_party/dom_distiller_js
	third_party/khronos
	third_party/libaom/source/libaom/third_party/vector
	third_party/libsecret
)
