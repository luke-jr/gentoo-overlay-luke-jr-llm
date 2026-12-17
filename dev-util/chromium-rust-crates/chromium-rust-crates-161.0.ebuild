# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Some of the Rust crates Chromium vendors (third_party/rust/chromium_crates_io/
# vendor/) contain generated code and data, as crates.io publishes them. This
# regenerates those files with their upstream generators, from their real inputs,
# and installs them at the paths of the files they replace
# (/usr/lib/chromium-rust-crates/SLOT/vendor/<crate>-<epoch>/...). The Chromium
# ebuild copies them over the originals, after checking the crates' versions
# (VERSIONS). Built once per Chromium major version.
#
# What, by which generator (sources at the commits the crates were published
# from, .cargo_vcs_info.json):
# - syn 2 and 3: src/gen/ (syn-internal-codegen)
# - regex-syntax: src/unicode_tables/ (ucd-generate 0.3.1, as regex-cli runs it,
#   from Unicode 16.0.0's UCD)
#   (and regex-automata's src/util/unicode_data/perl_word.rs, the same table)
# - unicode-ident: src/tables.rs (its generate tool, Unicode 18.0.0)
# - unicode-width: src/gen/ (scripts/unicode.py, Unicode 18.0.0)
# - rustfft: the SIMD prime-size butterflies (tools/gen_simd_butterflies)
# - read-fonts, write-fonts, skrifa: fontations' codegen, from its table
#   definitions, and its Python table scripts (all from one fontations commit,
#   whose generators and inputs give all three crates' files)
# - icu_capi's generated FFI code and icu_properties' enum values: ICU4X's codegen
#   (since 159, Chromium replaces ICU4X's data crates with its own baked data,
#   third_party/rust/icu4x_data, which the Chromium ebuild regenerates)
# - timezone_provider: temporal_rs' bakeddata, from IANA's tzdata (2025c): the compiled zoneinfo
#   provider only (since 161 the IANA normalizer is Chromium's own ICU4X data)
# - zoneinfo64's zoneinfo64.res: ICU's genrb, from ICU's zoneinfo64.txt (2025c)
# - harfrust_capi (160.0.8191.0 and later; Blink includes it): include/hr.h, the C API's header
#   (cbindgen, from the crate's src/lib.rs as its cbindgen.toml says: no dependencies are parsed,
#   so no cargo metadata is needed). Its other headers aren't included by Chromium.
SYN2_COMMIT="3295f9e9841785ac88a5e558c884854d5fb7d67f" # 2.0.119
SYN3_COMMIT="97ec37dda8a893a460066da694fd1eb7cb30538a" # 3.0.10
UNICODE_IDENT_COMMIT="c1ac3afb721f3cea6527bc2255340a04d0de3ca0" # 1.0.27
UNICODE_WIDTH_COMMIT="f8c8b20d0ef0102dc4c136bcd5a1b39d2aef8a69" # 0.2.3
RUSTFFT_COMMIT="4758ab0dd6f256c50ac8987c75c9cb96152dc2ca" # 6.4.1
FONTATIONS_COMMIT="73fab6938e44c6bd9f3afe2f4eda1cd66a603eec" # read-fonts 0.47.0
ICU4X_COMMIT="031d9e89f6a3fd26a14491e090729d46094328fd" # 2.4.0
TEMPORAL_COMMIT="6a5d18375acd62ba778726df68cdc9dd3d09f285" # timezone_provider 0.2.6
ICU_DATA_COMMIT="6e2dfbcdd5da2148f13e78e15c22fec5637ee4a2" # icu-data: tzdata 2025c
TZDATA_VER="2025c"
HARFRUST_COMMIT="bc38b4e8f1e42a67b063e23151346edcabdb0a91" # harfrust_capi 0.16.2

# The crates the generators are built with (from their Cargo.lock files: the
# tools' own, or files/*.Cargo.lock for those that don't commit one), minus
# CARGO_STUB_CRATES.
CRATES="
	addr2line@0.24.2
	addr2line@0.25.1
	adler2@2.0.1
	aho-corasick@1.1.5
	allocator-api2@0.2.21
	anstream@1.0.0
	anstyle@1.0.14
	anstyle-parse@1.0.0
	anstyle-query@1.1.5
	anyhow@1.0.104
	askama@0.16.1
	askama_derive@0.16.1
	askama_macros@0.16.1
	askama_parser@0.16.1
	autocfg@1.5.1
	backtrace@0.3.74
	backtrace@0.3.75
	backtrace@0.3.76
	backtrace-ext@0.2.1
	basic-toml@0.1.10
	bitflags@1.3.2
	bitflags@2.13.2
	cfg-if@1.0.5
	clap@2.34.0
	cobs@0.3.0
	color-backtrace@0.7.4
	colorchoice@1.0.5
	colored@3.1.1
	core_maths@0.1.1
	crc32fast@1.5.2
	crossbeam-deque@0.8.8
	crossbeam-epoch@0.9.21
	crossbeam-utils@0.8.23
	databake@0.2.1
	databake-derive@0.2.0
	deranged@0.5.9
	displaydoc@0.2.5
	displaydoc@0.2.7
	either@1.19.0
	elsa@1.11.2
	env_filter@2.0.0
	env_logger@0.11.11
	equivalent@1.0.2
	equivalent@1.0.3
	erased-serde@0.4.10
	fastrand@2.5.0
	filetime@0.2.27
	flate2@1.1.10
	foldhash@0.2.0
	fst@0.4.7
	getrandom@0.4.3
	gimli@0.31.1
	gimli@0.32.3
	glob@0.3.4
	handlebars@5.1.0
	hashbrown@0.16.0
	hashbrown@0.16.1
	hashbrown@0.17.1
	heck@0.4.1
	heck@0.5.0
	home@0.5.11
	indexmap@2.11.4
	indexmap@2.14.0
	indexmap@2.14.2
	indoc@2.0.8
	inflections@1.1.1
	is-terminal@0.4.17
	is_ci@1.2.0
	is_terminal_polyfill@1.70.2
	itertools@0.14.0
	itoa@1.0.10
	itoa@1.0.15
	itoa@1.0.18
	jiff@0.2.38
	jiff-core@0.1.1
	libc@0.2.190
	libc@0.2.191
	libm@0.2.16
	linux-raw-sys@0.12.1
	litemap@0.8.0
	log@0.4.21
	log@0.4.34
	matrixmultiply@0.3.10
	memchr@2.7.1
	memchr@2.8.3
	miette@5.10.0
	miette-derive@5.10.0
	miniz_oxide@0.8.9
	miniz_oxide@0.9.1
	ndarray@0.16.1
	num-bigint@0.4.8
	num-complex@0.4.6
	num-conv@0.2.2
	num-integer@0.1.47
	num-rational@0.4.2
	num-traits@0.2.19
	num_threads@0.1.7
	object@0.36.7
	object@0.37.3
	once_cell@1.19.0
	once_cell@1.21.4
	ordered-float@2.10.1
	owo-colors@3.5.0
	parse-zoneinfo@0.5.0
	percent-encoding@2.3.2
	pest@2.7.8
	pest_derive@2.7.8
	pest_generator@2.7.8
	pest_meta@2.7.8
	postcard@1.1.3
	powerfmt@0.2.0
	prettyplease@0.2.37
	prettyplease@0.3.0
	proc-macro2@1.0.79
	proc-macro2@1.0.107
	quote@1.0.35
	quote@1.0.45
	quote@1.0.47
	rawpointer@0.2.1
	rayon@1.10.0
	rayon@1.12.0
	rayon-core@1.12.1
	rayon-core@1.13.0
	regex@1.13.1
	regex-automata@0.4.18
	regex-lite@0.1.0
	regex-syntax@0.8.11
	rustc-demangle@0.1.28
	rustc-hash@2.1.1
	rustc-hash@2.1.2
	rustfmt-wrapper@0.2.1
	rustix@1.1.5
	ryu@1.0.17
	same-file@1.0.6
	semver@1.0.28
	serde@1.0.197
	serde@1.0.228
	serde@1.0.229
	serde-aux@4.7.0
	serde-value@0.7.0
	serde_core@1.0.228
	serde_core@1.0.229
	serde_derive@1.0.197
	serde_derive@1.0.228
	serde_derive@1.0.229
	serde_json@1.0.114
	serde_json@1.0.150
	serde_json@1.0.154
	serde_spanned@0.6.9
	serde_spanned@1.1.2
	simd-adler32@0.3.10
	simple_logger@5.2.0
	smallvec@1.16.3
	smawk@0.3.3
	stable_deref_trait@1.2.0
	stable_deref_trait@1.2.1
	strsim@0.8.0
	supports-color@2.1.0
	supports-hyperlinks@2.1.0
	supports-unicode@2.1.0
	syn@2.0.53
	syn@2.0.118
	syn@2.0.119
	syn@3.0.9
	synstructure@0.13.2
	synstructure@0.14.0
	tar@0.4.46
	tempfile@3.27.0
	termcolor@1.4.1
	terminal_size@0.1.17
	textwrap@0.11.0
	textwrap@0.15.2
	thiserror@1.0.58
	thiserror@1.0.69
	thiserror@2.0.20
	thiserror-impl@1.0.58
	thiserror-impl@1.0.69
	thiserror-impl@2.0.20
	time@0.3.55
	time-core@0.1.9
	time-macros@0.2.32
	tinystr@0.8.3
	toml@0.8.23
	toml@1.1.8+spec-1.1.0
	toml_datetime@0.6.11
	toml_datetime@1.1.2+spec-1.1.0
	toml_edit@0.22.27
	toml_parser@1.1.5+spec-1.1.0
	toml_write@0.1.2
	toolchain_find@0.4.0
	twox-hash@2.1.5
	typed-path@0.12.3
	typeid@1.0.3
	ucd-generate@0.3.1
	ucd-parse@0.1.13
	ucd-trie@0.1.6
	ucd-trie@0.1.7
	ucd-util@0.2.2
	unicode-ident@1.0.12
	unicode-ident@1.0.18
	unicode-ident@1.0.27
	unicode-linebreak@0.1.5
	unicode-width@0.1.10
	unicode-width@0.1.14
	utf16_iter@1.0.5
	utf8_iter@1.0.4
	utf8parse@0.2.2
	walkdir@2.5.0
	winnow@0.7.15
	winnow@1.0.4
	write16@1.0.0
	xflags@0.3.2
	xflags-macros@0.3.2
	yoke@0.8.2
	yoke-derive@0.8.2
	zerofrom@0.1.6
	zerofrom-derive@0.1.6
	zerotrie@0.2.4
	zerovec@0.11.6
	zerovec-derive@0.11.3
	zip@9.0.4
	zmij@1.0.21
	zmij@1.0.23
"

# Locked, but never built here (other platforms, unused features, tests).
CARGO_STUB_CRATES="
	ahash@0.7.8
	android_system_properties@0.1.5
	anes@0.1.6
	anstyle-wincon@3.0.11
	arrayvec@0.7.8
	atoi@2.0.0
	autocfg@1.4.0
	base64@0.22.1
	bincode@1.3.3
	bitvec@1.1.1
	block-buffer@0.10.4
	bumpalo@3.17.0
	bumpalo@3.20.3
	bytecheck@0.6.12
	bytecheck_derive@0.6.12
	bytemuck@1.25.2
	bytemuck_derive@1.12.1
	byteorder@1.5.0
	bytes@1.11.1
	bytes@1.12.1
	calendrical_calculations@0.2.4
	cast@0.3.0
	cc@1.2.24
	cc@1.8.0
	cfg-if@1.0.0
	cfg_aliases@0.2.2
	chrono@0.4.45
	chrono-tz@0.10.4
	ciborium@0.2.2
	ciborium-io@0.2.2
	ciborium-ll@0.2.2
	clap@4.6.7
	clap_builder@4.6.7
	clap_derive@4.6.7
	clap_lex@1.0.1
	combine@4.6.7
	console@0.16.6
	core-foundation-sys@0.8.7
	cpufeatures@0.2.12
	criterion@0.5.1
	criterion-plot@0.5.0
	crunchy@0.2.4
	crypto-common@0.1.6
	defmt@1.2.0
	defmt-macros@1.2.0
	defmt-parser@1.1.0
	detone@1.0.1
	dhat@0.3.3
	digest@0.10.7
	dlmalloc@0.2.14
	dyn-clone@1.0.20
	embedded-io@0.4.0
	embedded-io@0.6.1
	encode_unicode@1.0.0
	errno@0.3.14
	find-msvc-tools@0.1.14
	funty@2.0.0
	generic-array@0.14.7
	getrandom@0.2.17
	getrandom@0.3.4
	half@2.4.1
	harfbuzz-traits@0.6.0
	hashbrown@0.12.3
	hermit-abi@0.5.3
	http@1.5.0
	httparse@1.10.1
	iai@0.1.1
	iana-time-zone@0.1.65
	iana-time-zone-haiku@0.1.2
	icu_calendar@2.2.1
	icu_calendar_data@2.2.0
	icu_collections@2.2.0
	icu_locale@2.2.0
	icu_locale_core@2.2.0
	icu_locale_data@2.2.0
	icu_provider@2.2.0
	icu_time@2.2.0
	icu_time_data@2.2.0
	insta@1.49.0
	itertools@0.10.5
	ixdtf@0.6.5
	jiff@0.2.16
	jiff-static@0.2.16
	jiff-static@0.2.38
	jiff-tzdb@0.1.4
	js-sys@0.3.77
	js-sys@0.3.94
	lazy_static@1.5.1
	libc@0.2.153
	libc@0.2.172
	libm@0.2.15
	libredox@0.1.25
	lock_api@0.4.14
	log@0.4.32
	mintex@0.1.4
	nix@0.31.3
	once_cell@1.18.0
	once_cell@1.21.3
	once_cell_polyfill@1.70.2
	oorandom@11.1.5
	parking_lot@0.12.5
	parking_lot_core@0.9.12
	paste@1.0.15
	phf@0.12.1
	phf_shared@0.12.1
	plain@0.2.3
	plotters@0.3.7
	plotters-backend@0.3.7
	plotters-svg@0.3.7
	portable-atomic@1.15.0
	portable-atomic-util@0.2.8
	potential_utf@0.1.3
	ppv-lite86@0.2.21
	ptr_meta@0.1.4
	ptr_meta_derive@0.1.4
	r-efi@5.3.0
	r-efi@6.0.0
	radium@0.7.0
	rand@0.9.5
	rand_chacha@0.9.0
	rand_core@0.9.5
	rand_distr@0.5.1
	rand_pcg@0.9.0
	redox_syscall@0.5.18
	redox_syscall@0.9.4
	ref-cast@1.0.27
	ref-cast-impl@1.0.27
	rend@0.4.2
	resb@0.1.2
	ring@0.17.14
	rkyv@0.7.46
	rkyv_derive@0.7.46
	rmp@0.8.14
	rmp-serde@1.3.0
	rustc-hash@1.1.0
	rustls@0.23.46
	rustls-pki-types@1.15.1
	rustls-webpki@0.103.15
	rustversion@1.0.21
	rustversion@1.0.23
	ryu@1.0.23
	schemars@1.2.3
	scopeguard@1.2.0
	seahash@4.1.0
	serde-json-core@0.6.0
	sha2@0.10.8
	shlex@1.3.0
	shlex@2.0.1
	simdutf8@0.1.5
	similar@2.7.0
	siphasher@1.0.4
	strsim@0.11.1
	subtle@2.6.1
	syn@1.0.109
	tap@1.0.1
	thiserror@2.0.21
	thiserror-impl@2.0.21
	thousands@0.2.0
	tinytemplate@1.2.1
	tinyvec@1.13.3
	typenum@1.17.0
	tzif@0.4.0
	unicode-bidi@0.3.18
	untrusted@0.9.0
	ureq@3.2.1
	ureq-proto@0.5.3
	utf8-zero@0.8.1
	uuid@1.20.0
	version_check@0.9.4
	version_check@0.9.5
	wasi@0.11.1+wasi-snapshot-preview1
	wasip2@1.0.1+wasi-0.2.4
	wasm-bindgen@0.2.100
	wasm-bindgen@0.2.117
	wasm-bindgen-backend@0.2.100
	wasm-bindgen-macro@0.2.100
	wasm-bindgen-macro@0.2.117
	wasm-bindgen-macro-support@0.2.100
	wasm-bindgen-macro-support@0.2.117
	wasm-bindgen-shared@0.2.100
	wasm-bindgen-shared@0.2.117
	web-sys@0.3.94
	web-time@1.1.0
	webpki-roots@1.0.10
	winapi@0.3.9
	winapi-i686-pc-windows-gnu@0.4.0
	winapi-util@0.1.11
	winapi-x86_64-pc-windows-gnu@0.4.0
	windows-core@0.61.2
	windows-implement@0.60.0
	windows-interface@0.59.1
	windows-link@0.1.1
	windows-link@0.2.1
	windows-result@0.3.4
	windows-strings@0.4.2
	windows-sys@0.52.0
	windows-sys@0.59.0
	windows-sys@0.61.2
	windows-targets@0.52.6
	windows_aarch64_gnullvm@0.52.6
	windows_aarch64_msvc@0.52.6
	windows_i686_gnu@0.52.6
	windows_i686_gnullvm@0.52.6
	windows_i686_msvc@0.52.6
	windows_x86_64_gnu@0.52.6
	windows_x86_64_gnullvm@0.52.6
	windows_x86_64_msvc@0.52.6
	wit-bindgen@0.46.0
	writeable@0.6.2
	wyz@0.5.1
	zerocopy@0.8.63
	zerocopy-derive@0.8.63
	zeroize@1.8.2
	zlib-rs@0.6.8
	zoneinfo64@0.3.0
"

# Newest rust-version among the crates.
RUST_MIN_VER="1.88.0"
RUST_REQ_USE="rustfmt"
PYTHON_COMPAT=( python3_{12..15} )

inherit cargo cargo-stubs

DESCRIPTION="Regenerated generated files of the Rust crates Chromium vendors"
HOMEPAGE="https://chromium.googlesource.com/chromium/src/+/main/third_party/rust/"
_gh() { # repository commit [name]
	echo "https://github.com/${1}/archive/${2}.tar.gz -> ${3:-${1#*/}}-${2}.gh.tar.gz"
}
SRC_URI="
	$(_gh dtolnay/syn ${SYN2_COMMIT})
	$(_gh dtolnay/syn ${SYN3_COMMIT})
	$(_gh dtolnay/unicode-ident ${UNICODE_IDENT_COMMIT})
	$(_gh unicode-rs/unicode-width ${UNICODE_WIDTH_COMMIT})
	$(_gh ejmahler/RustFFT ${RUSTFFT_COMMIT} rustfft)
	$(_gh googlefonts/fontations ${FONTATIONS_COMMIT})
	$(_gh unicode-org/icu4x ${ICU4X_COMMIT})
	$(_gh boa-dev/temporal ${TEMPORAL_COMMIT} temporal_rs)
	$(_gh harfbuzz/harfrust ${HARFRUST_COMMIT})
	https://unicode.org/Public/16.0.0/ucd/UCD.zip -> unicode-data-16.0.0-UCD.zip
	https://www.unicode.org/Public/18.0.0/ucd/UCD.zip -> unicode-data-18.0.0-UCD.zip
	https://data.iana.org/time-zones/releases/tzdata${TZDATA_VER}.tar.gz
	https://raw.githubusercontent.com/unicode-org/icu-data/${ICU_DATA_COMMIT}/tzdata/icunew/${TZDATA_VER}/44/zoneinfo64.txt
		-> icu-data-zoneinfo64-${TZDATA_VER}.txt
	${CARGO_CRATE_URIS}
"
unset -f _gh
S="${WORKDIR}"

# What is installed: the generated files of the crates above.
LICENSE="Apache-2.0 MIT Unicode-3.0 public-domain"
SLOT="$(ver_cut 1)"
KEYWORDS=""
RESTRICT="test"

# genrb (zoneinfo64.res); cbindgen (harfrust_capi's hr.h).
BDEPEND="
	app-arch/unzip
	dev-libs/icu
	dev-util/cbindgen
"

src_unpack() {
	local a
	for a in ${A}; do
		case ${a} in
			# Unpacked where they are used (tzdata: to the current directory).
			*.crate|*.txt|unicode-data-*|tzdata*) ;;
			*) unpack "${a}" ;;
		esac
	done
	mkdir -p "${WORKDIR}"/ucd-{16,18}.0.0 || die
	unzip -qo "${DISTDIR}/unicode-data-16.0.0-UCD.zip" -d "${WORKDIR}/ucd-16.0.0" || die
	unzip -qo "${DISTDIR}/unicode-data-18.0.0-UCD.zip" -d "${WORKDIR}/ucd-18.0.0" || die

	# Lockfiles for the tools that don't commit one.
	cp "${FILESDIR}/${PN}-160-fontations.Cargo.lock" "fontations-${FONTATIONS_COMMIT}/Cargo.lock" || die
	cp "${FILESDIR}/${PN}-159-unicode-ident.Cargo.lock" "unicode-ident-${UNICODE_IDENT_COMMIT}/generate/Cargo.lock" || die
	cp "${FILESDIR}/${PN}-156-syn-2-codegen.Cargo.lock" "syn-${SYN2_COMMIT}/codegen/Cargo.lock" || die
	cp "${FILESDIR}/${PN}-157-syn-3-codegen.Cargo.lock" "syn-${SYN3_COMMIT}/codegen/Cargo.lock" || die

	# Only some of ICU4X's and temporal_rs' workspace members are built (see the
	# patches; temporal_rs' root package is a member too): drop what the others
	# need from their lockfiles.
	"${EPYTHON}" "${FILESDIR}/${PN}-prune-lock.py" "icu4x-${ICU4X_COMMIT}/Cargo.lock" codegen || die
	"${EPYTHON}" "${FILESDIR}/${PN}-prune-lock.py" "temporal-${TEMPORAL_COMMIT}/Cargo.lock" bakeddata temporal_rs || die

	cargo_crate_unpack
	cargo_gen_config
	local CARGO_STUB_LOCKFILE="
		${WORKDIR}/fontations-${FONTATIONS_COMMIT}/Cargo.lock
		${WORKDIR}/unicode-ident-${UNICODE_IDENT_COMMIT}/generate/Cargo.lock
		${WORKDIR}/syn-${SYN2_COMMIT}/codegen/Cargo.lock
		${WORKDIR}/syn-${SYN3_COMMIT}/codegen/Cargo.lock
		${WORKDIR}/icu4x-${ICU4X_COMMIT}/Cargo.lock
		${WORKDIR}/temporal-${TEMPORAL_COMMIT}/Cargo.lock
		${WORKDIR}/RustFFT-${RUSTFFT_COMMIT}/tools/gen_simd_butterflies/Cargo.lock
		${ECARGO_VENDOR}/ucd-generate-0.3.1/Cargo.lock
	"
	cargo_stub_crates
}

src_prepare() {
	local p d
	for p in fontations icu4x temporal unicode-ident; do
		case ${p} in
			fontations) d=${WORKDIR}/fontations-${FONTATIONS_COMMIT} ;;
			icu4x) d=${WORKDIR}/icu4x-${ICU4X_COMMIT} ;;
			temporal) d=${WORKDIR}/temporal-${TEMPORAL_COMMIT} ;;
			unicode-ident) d=${WORKDIR}/unicode-ident-${UNICODE_IDENT_COMMIT} ;;
		esac
		pushd "${d}" >/dev/null || die
		case ${p} in
			fontations) eapply "${FILESDIR}/${PN}-157-${p}.patch" ;;
			icu4x) eapply "${FILESDIR}/${PN}-159-${p}.patch" ;;
			*) eapply "${FILESDIR}/${PN}-156-${p}.patch" ;;
		esac
		popd >/dev/null || die
	done
	eapply_user
}

# Runs cargo in the given directory, with its own target directory.
_cargo_in() {
	local dir=${1}
	shift
	pushd "${dir}" >/dev/null || die
	local -x CARGO_TARGET_DIR="${WORKDIR}/target/${dir##*/}"
	set -- "${CARGO}" "$@"
	einfo "${@}"
	cargo_env "${@}" || die "cargo failed in ${dir}"
	popd >/dev/null || die
}

# Prints the path of a binary built by _cargo_in: _cargo_bin <directory name> <binary>
_cargo_bin() {
	local f
	for f in "${WORKDIR}/target/${1}"/{$(rust_abi)/,}release/"${2}"; do
		[[ -x ${f} ]] && { echo "${f}"; return; }
	done
	die "${2} was not built"
}

src_compile() {
	local -x PYTHONDONTWRITEBYTECODE=1 RUSTFMT="$(type -P rustfmt)"
	[[ -x ${RUSTFMT} ]] || die "rustfmt not found"
	local out="${WORKDIR}/out" d f
	mkdir -p "${out}" || die

	einfo "syn: src/gen/"
	for d in "syn-${SYN2_COMMIT}" "syn-${SYN3_COMMIT}"; do
		_cargo_in "${WORKDIR}/${d}/codegen" run --release --locked
	done

	einfo "regex-syntax: Unicode tables"
	_cargo_in "${ECARGO_VENDOR}/ucd-generate-0.3.1" build --release --locked
	local ucdgen
	ucdgen=$(_cargo_bin ucd-generate-0.3.1 ucd-generate) || die
	local tables="${out}/regex-syntax/src/unicode_tables"
	mkdir -p "${tables}" || die
	# regex's rustfmt.toml, for rustfmt to find above the tables.
	printf 'max_width = 79\nuse_small_heuristics = "max"\n' > "${out}/regex-syntax/rustfmt.toml" || die
	# regex-cli/cmd/generate/unicode.rs; the UCD directory's name ends up in the
	# files' headers.
	pushd "${WORKDIR}" >/dev/null || die
	local -a gen=(
		"age.rs age --chars"
		"case_folding_simple.rs case-folding-simple --chars --all-pairs"
		"general_category.rs general-category --chars --exclude surrogate"
		"grapheme_cluster_break.rs grapheme-cluster-break --chars"
		"property_bool.rs property-bool --chars"
		"property_names.rs property-names"
		"property_values.rs property-values --include gc,script,scx,age,gcb,wb,sb"
		"script.rs script --chars"
		"script_extension.rs script-extension --chars"
		"sentence_break.rs sentence-break --chars"
		"word_break.rs word-break --chars"
		"perl_word.rs perl-word --chars"
		"perl_decimal.rs general-category --chars --include decimalnumber"
		"perl_space.rs property-bool --chars --include whitespace"
	)
	local g file cmd args
	for g in "${gen[@]}"; do
		read -r file cmd args <<<"${g}"
		# shellcheck disable=SC2086
		"${ucdgen}" ${cmd} ucd-16.0.0 ${args} > "${tables}/${file}" || die "ucd-generate ${cmd} failed"
		"${RUSTFMT}" "${tables}/${file}" || die
	done
	popd >/dev/null || die

	einfo "unicode-ident: src/tables.rs"
	d="${WORKDIR}/unicode-ident-${UNICODE_IDENT_COMMIT}"
	# It reads only UCD/DerivedCoreProperties.txt.
	ln -s "${WORKDIR}/ucd-18.0.0" "${d}/UCD" || die
	_cargo_in "${d}" run --release --locked --manifest-path generate/Cargo.toml

	einfo "unicode-width: src/gen/"
	d="${WORKDIR}/unicode-width-${UNICODE_WIDTH_COMMIT}/scripts"
	# The script reads the UCD files (by their base names) from its directory, and emoji-test.txt
	# from ../tests (in the repository), and downloads any that are missing: make that an error.
	for f in "${WORKDIR}"/ucd-18.0.0/{,auxiliary/,extracted/}*.txt \
		"${WORKDIR}"/ucd-18.0.0/emoji/emoji-{data,variation-sequences}.txt; do
		ln -s "${f}" "${d}/" || die
	done
	sed -i 's|^\( *\)urllib.request.urlretrieve($|\1sys.exit(f"{localname} is missing")\n&|' "${d}"/unicode.py || die
	grep -q 'sys.exit(f"{localname} is missing")' "${d}"/unicode.py ||
		die "Failed to disable unicode-width's downloads"
	# It writes all of src/gen/: remove the published copies first, so that only its output is
	# installed.
	rm "${d}"/../src/gen/*.rs || die
	pushd "${d}" >/dev/null || die
	"${EPYTHON}" unicode.py || die "unicode-width's unicode.py failed"
	popd >/dev/null || die

	einfo "rustfft: SIMD butterflies"
	d="${WORKDIR}/RustFFT-${RUSTFFT_COMMIT}"
	_cargo_in "${d}/tools/gen_simd_butterflies" build --release --locked
	local arch
	for arch in sse neon wasm_simd; do
		mkdir -p "${out}/rustfft/src/${arch}" || die
		"$(_cargo_bin gen_simd_butterflies gen_simd_butterflies)" ${arch} 7 11 13 17 19 23 29 31 > "${out}/rustfft/src/${arch}/${arch}_prime_butterflies.rs" ||
			die "gen_simd_butterflies ${arch} failed"
	done

	einfo "fontations: read-fonts, write-fonts, skrifa"
	d="${WORKDIR}/fontations-${FONTATIONS_COMMIT}"
	_cargo_in "${d}" run --release --locked --bin=codegen -- resources/codegen_plan.toml
	pushd "${d}/read-fonts/scripts" >/dev/null || die
	"${EPYTHON}" gen_agl.py || die
	"${EPYTHON}" gen_tables.py || die
	popd >/dev/null || die
	pushd "${d}/skrifa/scripts" >/dev/null || die
	"${EPYTHON}" gen_autohint_styles.py || die
	popd >/dev/null || die

	einfo "ICU4X: icu_capi and icu_properties"
	_cargo_in "${WORKDIR}/icu4x-${ICU4X_COMMIT}" run --release -p codegen

	einfo "timezone_provider: tzdata ${TZDATA_VER}"
	d="${WORKDIR}/tzdata"
	mkdir -p "${d}" || die
	tar -xzf "${DISTDIR}/tzdata${TZDATA_VER}.tar.gz" -C "${d}" || die
	emake -C "${d}" rearguard.zi
	local -x TZDATA_DIR="${d}"
	_cargo_in "${WORKDIR}/temporal-${TEMPORAL_COMMIT}" run --release -p bakeddata

	einfo "zoneinfo64: zoneinfo64.res"
	mkdir -p "${out}/zoneinfo64" || die
	cp "${DISTDIR}/icu-data-zoneinfo64-${TZDATA_VER}.txt" "${WORKDIR}/zoneinfo64.txt" || die
	genrb -q -d "${out}/zoneinfo64" "${WORKDIR}/zoneinfo64.txt" || die "genrb failed"

	einfo "harfrust_capi: include/hr.h"
	mkdir -p "${out}/harfrust_capi" || die
	pushd "${WORKDIR}/harfrust-${HARFRUST_COMMIT}/harfrust_capi" >/dev/null || die
	cbindgen --config cbindgen.toml --output "${out}/harfrust_capi/hr.h" src/lib.rs ||
		die "cbindgen failed for harfrust_capi"
	popd >/dev/null || die
}

src_install() {
	local root="/usr/lib/${PN}/${SLOT}/vendor" v="${ED}/usr/lib/${PN}/${SLOT}/VERSIONS"
	# Directories that are generated as a whole (optionally: the files matching a
	# pattern): the Chromium ebuild checks that every file in them is replaced.
	local dirs="${ED}/usr/lib/${PN}/${SLOT}/DIRS"
	# _ins <Chromium's crate directory> <crate version> <destination> <files...>
	_ins() {
		local crate=${1} version=${2} dest=${3}
		shift 3
		insinto "${root}/${crate}/${dest}"
		doins "$@"
		grep -qx "${crate} ${version}" "${v}" 2>/dev/null || echo "${crate} ${version}" >> "${v}" || die
	}
	dodir "/usr/lib/${PN}/${SLOT}"
	local w="${WORKDIR}" out="${WORKDIR}/out" c
	_ins syn-v2 2.0.119 src/gen "${w}/syn-${SYN2_COMMIT}"/src/gen/*.rs
	_ins syn-v3 3.0.10 src/gen "${w}/syn-${SYN3_COMMIT}"/src/gen/*.rs
	_ins regex-syntax-v0_8 0.8.12 src/unicode_tables "${out}"/regex-syntax/src/unicode_tables/*.rs
	# regex-cli writes the same table for regex-automata (src/util/unicode_data/perl_word.rs).
	_ins regex-automata-v0_4 0.4.19 src/util/unicode_data "${out}/regex-syntax/src/unicode_tables/perl_word.rs"
	_ins unicode-ident-v1 1.0.27 src "${w}/unicode-ident-${UNICODE_IDENT_COMMIT}/src/tables.rs"
	_ins unicode-width-v0_2 0.2.3 src/gen "${w}/unicode-width-${UNICODE_WIDTH_COMMIT}"/src/gen/*.rs
	for c in sse neon wasm_simd; do
		_ins rustfft-v6 6.4.1 src/${c} "${out}/rustfft/src/${c}/${c}_prime_butterflies.rs"
	done
	local f="${w}/fontations-${FONTATIONS_COMMIT}"
	_ins read-fonts-v0_47 0.47.0 generated "${f}"/read-fonts/generated/*.rs
	_ins read-fonts-v0_47 0.47.0 data/generated "${f}"/read-fonts/data/generated/*.rs
	_ins write-fonts-v0_56 0.56.0 generated "${f}"/write-fonts/generated/*.rs
	_ins skrifa-v0_50 0.50.0 generated "${f}/skrifa/generated/generated_autohint_styles.rs"
	local i="${w}/icu4x-${ICU4X_COMMIT}"
	_ins icu_capi-v2 2.4.0 src "${i}"/ffi/capi/src/{date,date_time,time,timezone,zoned_date,zoned_date_time,zoned_time,date_range,date_time_range,time_range}_formatter.rs \
		"${i}"/ffi/capi/src/properties_{enums,maps,names}.rs
	_ins icu_properties-v2 2.4.0 src "${i}/components/properties/src/enum_values.rs"
	# Not iana_normalizer.rs.data: since 161 Chromium's patch has timezone_provider use the
	# normalizer from its own baked ICU4X data (icu4x_temporal_data), so that file is gone from
	# the vendored crate (the Chromium ebuild dies on a file it can't replace).
	_ins timezone_provider-v0_2 0.2.6 src/data "${w}/temporal-${TEMPORAL_COMMIT}/provider/src/data/compiled_zoneinfo_provider.rs.data"
	_ins zoneinfo64-v0_3 0.3.0 src/data "${out}/zoneinfo64/zoneinfo64.res"
	_ins harfrust_capi-v0_16 0.16.2 include "${out}/harfrust_capi/hr.h"
	unset -f _ins

	local dir
	for dir in "syn-v2/src/gen *.rs" "syn-v3/src/gen *.rs" unicode-width-v0_2/src/gen \
		read-fonts-v0_47/generated read-fonts-v0_47/data/generated write-fonts-v0_56/generated; do
		[[ -d ${ED}${root}/${dir%% *} ]] || die "${dir%% *} not installed"
		echo "${dir}" >> "${dirs}" || die
	done
}
