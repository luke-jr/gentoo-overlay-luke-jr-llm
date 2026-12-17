# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# `cc_bindings_from_rs` (Chromium's `cpp_api_from_rust`) is always built.
# Chromium's tools/rust/build_crubit.py also builds `rs_bindings_from_cc`
# (`rust_api_from_cpp`): with USE=rust-api-from-cpp, this does too. Chromium 160
# enables it (build/config/rust.gni), but only uses it for the Rust ORB content
# sniffers (behind a feature flag that is off by default), so its ebuild turns
# rust_api_from_cpp off (copium's patches). 161's CBOR reader and writer (Rust,
# with no C++ fallback since 160) need it.
#
# rs_bindings_from_cc parses C++ headers with Clang's libraries (LibTooling). It
# links the system's llvm-core/clang:${CRUBIT_LLVM_SLOT} (the shared libclang-cpp
# and libLLVM; Crubit's cargo build looks for static libraries, which Gentoo
# doesn't install): Crubit's CMake build targets LLVM 23.1, and its Clang API
# guards (rs_bindings_from_cc/clang_compat_macros.h) only go back to 2026-05-27,
# so LLVM 22 is too old. It needs no particular dev-lang/rust (no rustc_driver),
# and it is independent of the LLVM that builds Chromium.
#
# Version scheme: <dev-lang/rust version>_p<crubit commit date>, and one SLOT per
# version (installed in /usr/lib/crubit/${PV}):
# - The Rust part: cc_bindings_from_rs is a rustc driver
#   (#![feature(rustc_private)]) and links dynamically against the
#   librustc_driver-<hash>.so of one specific dev-lang/rust build, and it must
#   see the same compiler that builds Chromium's Rust code.
# - The commit: each Chromium major version pins its own (its bindings must match
#   the Crubit support library it ships), so several can be installed for one Rust.
# - The commit must match CRUBIT_REVISION in Chromium's
#   tools/rust/update_rust.py (160.0.8195.3: eb002c31665f..., 2026-11-26).
CRUBIT_COMMIT="eb002c31665fa41c640479d29dc5655919900c72"

# Generated from Crubit's Cargo.lock (all registry packages; cargo resolves the
# whole workspace offline even though only 42 of these are compiled for
# cc_bindings_from_rs, and some more for rs_bindings_from_cc), minus
# CARGO_STUB_CRATES.
CRATES="
	aho-corasick@1.1.5
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anyhow@1.0.104
	autocfg@1.5.1
	base64@0.22.1
	bitflags@2.13.1
	camino@1.2.5
	cargo_metadata@0.23.1
	cargo-platform@0.3.3
	cc@1.4.4
	cfg-if@1.0.4
	clap@4.6.7
	clap_builder@4.6.7
	clap-cargo@0.18.3
	clap_derive@4.6.7
	clap_lex@1.1.0
	colorchoice@1.0.5
	either@1.18.0
	errno@0.3.14
	fastrand@2.5.0
	find-msvc-tools@0.1.11
	flagset@0.4.7
	futures@0.3.34
	futures-channel@0.3.34
	futures-core@0.3.34
	futures-executor@0.3.34
	futures-io@0.3.34
	futures-macro@0.3.34
	futures-sink@0.3.34
	futures-task@0.3.34
	futures-timer@3.0.4
	futures-util@0.3.34
	genco@0.20.0
	genco-macros@0.20.0
	getrandom@0.4.3
	googletest@0.14.3
	googletest_macro@0.14.3
	heck@0.5.0
	indenter@0.3.4
	is_terminal_polyfill@1.70.2
	itertools@0.13.0
	itoa@1.0.18
	jobserver@0.1.35
	libc@0.2.189
	linux-raw-sys@0.12.1
	memchr@2.8.3
	num-traits@0.2.19
	object@0.36.7
	once_cell@1.21.4
	open-enum@0.5.3
	open-enum-derive@0.5.3
	phf@0.11.3
	phf_generator@0.11.3
	phf_macros@0.11.3
	phf_shared@0.11.3
	pin-project-lite@0.2.17
	proc-macro2@1.0.107
	quote@1.0.47
	rand@0.8.8
	rand_core@0.6.4
	regex@1.13.1
	regex-automata@0.4.18
	regex-syntax@0.8.11
	relative-path@2.0.3
	rstest@0.16.0
	rstest_macros@0.16.0
	rustc-stable-hash@0.1.2
	rustc_version@0.4.1
	rustix@1.1.4
	rustversion@1.0.23
	semver@1.0.28
	serde@1.0.229
	serde_core@1.0.229
	serde_derive@1.0.229
	serde_json@1.0.151
	shlex@2.0.1
	siphasher@1.0.3
	slab@0.4.12
	smallvec@1.16.6
	static_assertions@1.1.0
	strsim@0.11.1
	syn@1.0.109
	syn@2.0.119
	syn@3.0.4
	tempfile@3.27.0
	thiserror@2.0.20
	thiserror-impl@2.0.20
	unicode-ident@1.0.27
	utf8parse@0.2.2
	zmij@1.0.23
"

# Never built on Linux (see cargo-stubs.eclass).
CARGO_STUB_CRATES="
	anstyle-wincon@3.0.11
	once_cell_polyfill@1.70.2
	r-efi@6.0.0
	windows-link@0.2.1
	windows-sys@0.61.2
"

# Pin to exactly the Rust slot encoded in PV. The build needs the rustc-dev
# component (the compiler's own crates, see src_prepare) of that very
# dev-lang/rust build: see BDEPEND. No RUST_REQ_USE, which can't say "either
# flag"; rust.eclass uses dev-lang/rust when it is installed, which BDEPEND
# makes sure of.
RUST_MIN_VER="$(ver_cut 1-3)"
RUST_MAX_VER="${RUST_MIN_VER}"

PYTHON_COMPAT=( python3_{12..15} )

inherit cargo cargo-stubs flag-o-matic rust-toolchain

DESCRIPTION="Crubit's cc_bindings_from_rs and rs_bindings_from_cc (Rust/C++ bindings), for Chromium"
HOMEPAGE="https://github.com/google/crubit"
SRC_URI="
	https://github.com/google/crubit/archive/${CRUBIT_COMMIT}.tar.gz -> ${PN}-${CRUBIT_COMMIT}.gh.tar.gz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/${PN}-${CRUBIT_COMMIT}"

# The LLVM that rs_bindings_from_cc links (USE=rust-api-from-cpp), and the date of its
# branch (CRUBIT_LLVM_DEV_DATE: Crubit's cmake/rs_bindings_from_cc/hashes.cmake,
# _crubit_llvm_branch_date_23).
CRUBIT_LLVM_SLOT=23
CRUBIT_LLVM_DEV_DATE=20260714

LICENSE="Apache-2.0-with-LLVM-exceptions"
# Dependent crate licenses (only the crates linked into cc_bindings_from_rs; the
# ones rs_bindings_from_cc adds are all MIT or Apache-2.0)
LICENSE+=" Apache-2.0 MIT Unicode-3.0 || ( MIT Unlicense )"
SLOT="${PV}"
# The dev-lang/rust slot this is built against.
CRUBIT_RUST_SLOT="$(ver_cut 1-3)"
KEYWORDS="~amd64 ~arm64"
IUSE="rust-api-from-cpp"
# Crubit's tests need googletest + Bazel-only fixtures; Chromium doesn't run them either.
RESTRICT="test"

# rustc-dev: dev-lang/rust with USE=rustc-dev installs it into the slot's
# sysroot (::gentoo since 2026-11-08); with USE=dist (older ::gentoo too) it is
# only in the dist tarball, which src_prepare unpacks. "(-)": older ebuilds
# lack the flag. dev-lang/rust-bin's rustc-dev isn't used: Chromium checks that
# Crubit belongs to its (source) dev-lang/rust.
BDEPEND="
	|| (
		dev-lang/rust:${CRUBIT_RUST_SLOT}[rustc-dev(-)]
		dev-lang/rust:${CRUBIT_RUST_SLOT}[dist(-)]
	)
"
BDEPEND+="
	rust-api-from-cpp? ( llvm-core/clang:${CRUBIT_LLVM_SLOT} )
"
# Run time: the librustc_driver-<hash>.so this was linked against.
RDEPEND="
	dev-lang/rust:${CRUBIT_RUST_SLOT}
	rust-api-from-cpp? (
		llvm-core/clang:${CRUBIT_LLVM_SLOT}=
		llvm-core/llvm:${CRUBIT_LLVM_SLOT}=
	)
"
DEPEND="${RDEPEND}"

QA_FLAGS_IGNORED="usr/lib/crubit/${PV}/bin/cc_bindings_from_rs usr/lib/crubit/${PV}/bin/rs_bindings_from_cc"

PATCHES=(
	# For rs_bindings_from_cc (USE=rust-api-from-cpp): link the system's shared Clang and LLVM.
	"${FILESDIR}"/crubit-20261126-clang-shared-libs.patch
	# rs_bindings_from_cc follows LLVM's main branch: also build against LLVM 23.1.
	"${FILESDIR}"/crubit-20261126-llvm-23.patch
)

src_prepare() {
	default

	# Its support library's ctor crate uses core::mem::DropGuard, stable only since Rust 1.100:
	# with an older Rust, enable the feature (Chromium's Crubit config allows it, see the
	# Chromium ebuild's chromium-160-crubit-drop-guard-feature.patch).
	if ver_test "${CRUBIT_RUST_SLOT}" -lt 1.100; then
		sed -i 's/^#!\[feature(auto_traits, negative_impls, allow_internal_unstable)\]$/#![feature(auto_traits, negative_impls, allow_internal_unstable, drop_guard)]/' \
			support/ctor.rs || die
		grep -q '^#!\[feature(.*drop_guard)\]$' support/ctor.rs || die "Failed to enable drop_guard in support/ctor.rs"
	fi

	# cc_bindings_from_rs links the compiler's own crates (rustc_driver,
	# rustc_middle, ...), the rustc-dev component. dev-lang/rust with
	# USE=rustc-dev installs it into the slot's sysroot: then build against
	# that. With only USE=dist it is just a tarball in /usr/lib/rust/<slot>/dist/,
	# so build against a private sysroot: the installed std (symlinks) plus the
	# rustc-dev crates. Nothing is written to the system Rust, and they're only
	# needed here: at run time the binary just loads the installed
	# librustc_driver.
	#
	# This is unpacked here rather than in src_unpack: the files (including
	# proc-macro .so files) come from the dev-lang/rust build on this machine,
	# not from SRC_URI, so post-unpack checks for prebuilt binaries don't apply.
	local triple=$(rust_abi)
	local rustroot="${BROOT}/usr/lib/rust/${CRUBIT_RUST_SLOT}"
	local rustlib="${rustroot}/lib/rustlib/${triple}/lib" sr drv
	if compgen -G "${rustlib}/librustc_middle-*.rmeta" >/dev/null; then
		einfo "Using the rustc-dev crates installed in ${rustlib}"
		CRUBIT_SYSROOT=
		sr=${rustlib}
	else
		local tarball="${rustroot}/dist/rustc-dev-${CRUBIT_RUST_SLOT}-${triple}.tar.xz"
		[[ -f ${tarball} ]] ||
			die "rustc-dev not found: re-emerge dev-lang/rust:${CRUBIT_RUST_SLOT} with USE=rustc-dev (or USE=dist)"

		CRUBIT_SYSROOT="${WORKDIR}/sysroot"
		sr="${CRUBIT_SYSROOT}/lib/rustlib/${triple}/lib"
		mkdir -p "${sr}" || die
		ln -s "${rustlib}/"* "${sr}/" || die

		einfo "Unpacking rustc-dev from ${tarball} ..."
		tar -xJf "${tarball}" -C "${WORKDIR}" --wildcards \
			"rustc-dev-${CRUBIT_RUST_SLOT}-${triple}/rustc-dev/lib/rustlib/${triple}/lib/*" ||
			die "Failed to unpack rustc-dev"
		local f
		for f in "${WORKDIR}/rustc-dev-${CRUBIT_RUST_SLOT}-${triple}/rustc-dev/lib/rustlib/${triple}/lib/"*; do
			# The tarball has an empty lib/self-contained/ (rust-std has one too).
			[[ -d ${f} && -z $(ls -A "${f}") ]] && continue
			[[ -e ${sr}/${f##*/} ]] && die "rustc-dev file ${f##*/} collides with the installed ${rustlib}"
			mv "${f}" "${sr}/" || die
		done
	fi

	# The rustc-dev rmeta files only work with the librustc_driver they were
	# built with; its -Cmetadata hash is in the file name. Make sure they
	# belong to the installed compiler; the binary then resolves exactly that
	# file (rpath, see src_compile).
	drv=( "${sr}"/librustc_driver-*.so )
	[[ ${#drv[@]} -eq 1 && -f ${drv[0]} ]] || die "rustc-dev contains no single librustc_driver"
	local installed="${rustroot}/lib/${drv[0]##*/}"
	[[ -f ${installed} ]] ||
		die "rustc-dev in ${sr} does not match the installed rustc (${installed} missing); re-emerge dev-lang/rust:${CRUBIT_RUST_SLOT}"
	# Private sysroot: link against the installed (stripped) copy.
	[[ -z ${CRUBIT_SYSROOT} ]] || ln -sf "${installed}" "${drv[0]}" || die
}

src_compile() {
	# rustc_private and Crubit's other nightly features on a stable compiler.
	# (Chromium already exports RUSTC_BOOTSTRAP=1 for its own build.)
	local -x RUSTC_BOOTSTRAP=1
	# RUSTFLAGS as Portage gave them, for rs_bindings_from_cc (see below).
	CRUBIT_BASE_RUSTFLAGS="${RUSTFLAGS}"
	# --sysroot (private one only): see src_prepare. rpath: like build_crubit.py's
	# GetRustcDriverRpathFlags(), but pointing at the system Rust slot.
	# Not "local": cargo_env unsets RUSTFLAGS in a subshell after moving it into
	# CARGO_TARGET_*_RUSTFLAGS, and unsetting a caller's local re-exposes the
	# global value (e.g. RUSTFLAGS from make.conf), which cargo would then use
	# instead, without these flags. Phase functions don't leak variables anyway.
	[[ -z ${CRUBIT_SYSROOT} ]] || RUSTFLAGS+=" --sysroot=${CRUBIT_SYSROOT}"
	RUSTFLAGS+=" -C link-arg=-Wl,-rpath,${EPREFIX}/usr/lib/rust/${CRUBIT_RUST_SLOT}/lib"
	# librustc_driver links libLLVM-<major>.so of the system LLVM that
	# dev-lang/rust was built against; it is found at runtime via LLVM's LDPATH,
	# but the linker needs its directory.
	local llvm_major
	llvm_major=$("${RUSTC}" -vV | sed -n 's/^LLVM version: \([0-9]*\)\..*/\1/p')
	[[ -n ${llvm_major} ]] || die "Could not determine the LLVM version of ${RUSTC}"
	RUSTFLAGS+=" -L native=${BROOT}/usr/lib/llvm/${llvm_major}/$(get_libdir)"

	# Same selection as build_crubit.py: --locked, only the one binary.
	cargo_src_compile --locked -p cc_bindings_from_rs --bin cc_bindings_from_rs

	# Smoke test: loads the installed librustc_driver via the rpath.
	"$(cargo_target_dir)"/cc_bindings_from_rs --help >/dev/null ||
		die "cc_bindings_from_rs does not run"

	use rust-api-from-cpp || return

	# rs_bindings_from_cc: Crubit's cargo build (cargo/build/*.rs, see
	# docs/overview/cargo_build.md) compiles its C++ parts with the cc crate,
	# with the include directories in CLANG_INCLUDE_PATH, and links the Clang
	# and LLVM libraries: the shared ones in CLANG_LIB_SHARED_PATH (see the
	# patch), with an rpath, as LLVM's slot directory isn't in the default
	# search path. Without the rustc_driver flags above (it doesn't link it).
	local llvm_prefix="${ESYSROOT}/usr/lib/llvm/${CRUBIT_LLVM_SLOT}"
	local -x CLANG_INCLUDE_PATH="${llvm_prefix}/include"
	# Crubit's C++ uses Clang extensions (nullability qualifiers such as
	# _Nullable): build it with that LLVM's Clang.
	local -x CC="${BROOT}/usr/lib/llvm/${CRUBIT_LLVM_SLOT}/bin/clang"
	local -x CXX="${BROOT}/usr/lib/llvm/${CRUBIT_LLVM_SLOT}/bin/clang++"
	strip-unsupported-flags
	local -x CLANG_LIB_SHARED_PATH="${llvm_prefix}/$(get_libdir)"
	local -x CXXFLAGS="${CXXFLAGS} -DCRUBIT_LLVM_DEV_DATE=${CRUBIT_LLVM_DEV_DATE}"
	RUSTFLAGS="${CRUBIT_BASE_RUSTFLAGS}"
	RUSTFLAGS+=" -C link-arg=-Wl,-rpath,${EPREFIX}/usr/lib/llvm/${CRUBIT_LLVM_SLOT}/$(get_libdir)"
	cargo_src_compile --locked -p rs_bindings_from_cc --bin rs_bindings_from_cc

	"$(cargo_target_dir)"/rs_bindings_from_cc --help >/dev/null ||
		die "rs_bindings_from_cc does not run"
	# Where src_install points clang-resource-dir: that Clang's resource directory.
	[[ $(realpath "$("${CC}" -print-resource-dir)") == "${BROOT}/usr/lib/clang/${CRUBIT_LLVM_SLOT}" ]] ||
		die "Clang ${CRUBIT_LLVM_SLOT}'s resource directory is not ${BROOT}/usr/lib/clang/${CRUBIT_LLVM_SLOT}"
}

src_install() {
	# Same layout as Chromium's prebuilt toolchain package
	# (tools/rust/build_crubit.py: InstallCrubit()), rooted per Rust slot.
	local root="/usr/lib/crubit/${PV}"
	exeinto "${root}/bin"
	doexe "$(cargo_target_dir)"/cc_bindings_from_rs
	if use rust-api-from-cpp; then
		doexe "$(cargo_target_dir)"/rs_bindings_from_cc
		# Chromium passes rs_bindings_from_cc the resource directory (builtin headers such
		# as stddef.h) of the Clang that compiles Chromium, which can be another version:
		# this is the one of the Clang rs_bindings_from_cc is linked with, for Chromium's
		# rust_api_from_cpp_clang_resource_dir.
		dosym -r "/usr/lib/clang/${CRUBIT_LLVM_SLOT}" "${root}/clang-resource-dir"
	fi

	insinto "${root}/lib/third_party/crubit"
	doins -r BUILD.gn LICENSE crubit.gni support

	dodoc README.md
}

pkg_postinst() {
	elog "cc_bindings_from_rs is installed in ${EROOT}/usr/lib/crubit/${PV}/bin and is"
	elog "tied to the exact dev-lang/rust:${CRUBIT_RUST_SLOT} build installed now. If you rebuild"
	elog "dev-lang/rust:${CRUBIT_RUST_SLOT} (different flags can change its librustc_driver hash),"
	elog "rebuild ${CATEGORY}/${PN}:${SLOT} as well."
}
