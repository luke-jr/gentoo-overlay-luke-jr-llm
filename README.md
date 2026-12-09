# luke-jr-llm

> **Use at your own risk.** This overlay is maintained by an LLM (Claude), with only human
> direction. No human has fully reviewed it: not a Gentoo developer, not anyone else, not even the
> person directing it. It is not an official Gentoo repository. It patches and rebuilds a web
> browser, which is security-sensitive software; its changes may have bugs that upstream Chromium or
> `::gentoo` don't. Only amd64 has been built and tested, on one machine's configuration. There is
> no warranty of any kind (see the GPL-2 the ebuilds are distributed under). Read what an ebuild
> does before you build it.

Gentoo overlay (repository name `luke-jr-llm`): currently Chromium, built entirely from source, and
the tools that build needs. Example `/etc/portage/repos.conf/luke-jr-llm.conf`:

```ini
[luke-jr-llm]
location = /var/db/repos/luke-jr-llm
masters = gentoo
auto-sync = no
```

`www-client/chromium-159.0.8154.58`, `159.0.8154.59_pre-r1`, `159.0.8154.101_p2769_pre-r1` and `160.0.8195.35_p978_pre`, based on `::gentoo`'s
`chromium-151.0.7922.169-r1`. `::gentoo` removed `www-client/chromium` on 2026-11-05 (bug #982204),
with `www-client/chromium-common`, which this overlay now carries. Since that day its
`profiles/package.mask` masks only its own old versions (`<www-client/chromium-151.0.7922.169-r1`),
so this overlay's need no unmasking; remove any `package.unmask` entry for them, as it would also
override this overlay's own masks of vulnerable versions (see [`doc/chromium.md`](doc/chromium.md)).
The `chromium-2` eclass the build inherits from `::gentoo` stays, since `google-chrome`,
`vivaldi`, `opera` and `microsoft-edge` use it.
All are built from Google's official "lite" source tarballs.

See [`doc/chromium.md`](doc/chromium.md).

## Rules

What the packages here follow, beyond Gentoo's own policies:

- **No prebuilt binaries.** Everything is built from source; no bundled or third-party compiled code
  is used, and the ebuilds delete what the source tarballs ship (and die if any is left). The only
  exceptions are opt-in USE flags that say so (e.g. Chromium's `bundled-toolchain`).
- **No executable code downloaded at runtime**, apart from the JavaScript and WebAssembly that web
  pages themselves load. Data downloads (lists, dictionaries, certificates) are fine. One exception:
  "Translate this page" runs Google's translate script (fetched when you translate) on the page
  (see [`doc/chromium-runtime-downloads.md`](doc/chromium-runtime-downloads.md)).
- **Generated files are regenerated.** A checked-in generated file is not a source: it is made again
  from its inputs with its upstream generator, or replaced by one built here, and the checked-in copy
  is moved aside so the build cannot use it. Prebuilt JavaScript (minified, bundled or compiled) counts
  as generated. What stays as is, and why, is documented per package. Output identical to upstream's
  is a check that the regeneration is faithful, not a goal in itself.
- **Builds are offline.** Everything comes from `SRC_URI`, at the revisions upstream pins.
- **Ebuild phases:** `src_prepare` only applies patches and copies in files from installed packages;
  generating happens in `src_configure` (files the build configuration reads) or `src_compile`.
- **Your flags are used.** Tools built and run during the build are compiled with your own compiler and
  flags (GCC unless your configuration says otherwise), filtered only where clang rejects them
  (`strip-unsupported-flags`). The package's own code uses the compiler and flags its upstream build
  uses, as before.
- **Upstream behaviour and features stay** unless a rule above needs a change (Chromium's omnibox **AI
  Mode** button stays, for example). USE flags are not removed; build-only tools are `BDEPEND`.

## Packages

| Package | Why |
|---|---|
| `www-client/chromium-159.0.8154.58` | the browser: 159.0.8154.58, Google's Linux **Stable** release of 159 (2026-12-08; .58/.59 for Windows and Mac; `refs/branch-heads/8154@{#2442}`), from Google's "lite" tarball of it, with no fixes beyond the release. No `system-icu` USE flag: always the bundled ICU. `SLOT="stable"`, `amd64`. |
| `www-client/chromium-159.0.8154.59_pre-r1` | the browser: 159.0.8154.59, Google's **Early Stable** release of 159 (with .58: Windows and Mac, 2026-12-02; `refs/branch-heads/8154@{#2443}`), with no fixes beyond the release, kept at `~amd64` next to the Linux Stable .58 so that its users aren't pushed to downgrade; no source tarball of .59 (`_pre`): built from Google's "lite" tarball of 159.0.8154.58 plus `files/chromium-159.0.8154.58-to-159.0.8154.59.patch` (see its header: the VERSION commit and the stamps). No `system-icu` USE flag: always the bundled ICU. `SLOT="stable"`, `~amd64`. |
| `www-client/chromium-159.0.8154.101_p2769_pre-r1` | the browser: 159.0.8154.101, the newest tag of the 159 branch, plus the branch up to 8154@{#2769} (`_p2769`) and the fixes it carries (listed in the ebuild); no source tarball (`_pre`): built from Google's official "lite" tarball of 159.0.8154.58 plus `files/chromium-159.0.8154.58-to-159.0.8154.101.patch` and `files/chromium-159.0.8154.101-branch-fixes.patch` (see their headers). No `system-icu` USE flag: always the bundled ICU. 159 is Google's **Early Stable** (159.0.8154.58/.59, Windows and Mac), so `SLOT="stable/fixes"` (sub-slot: see below), `~amd64`: the bleeding-edge build of the Early Stable's major. The old major's (158's) bleeding edge was dropped when 159 became Early Stable. |
| `www-client/chromium-160.0.8195.35_p978_pre` | the browser: 160.0.8195.35, the newest tag of 160's release branch (`refs/branch-heads/8195`, cut 2026-12-01; the tag is 8195@{#969}), plus the branch up to 8195@{#978} (`_p978`) and the fixes it carries (listed in the ebuild); no source tarball (`_pre`): built from Google's lite tarball of 160.0.8195.11 (the newest 160 tarball; the Linux Beta is 160.0.8195.7) plus `files/chromium-160.0.8195.11-to-160.0.8195.35.patch` and `files/chromium-160.0.8195.35-branch-fixes.patch` (see their headers). 160 is Google's **Beta** (Linux Beta 160.0.8195.7 since 2026-12-02; this build has the branch past it), as a bleeding-edge build of its branch; until then it was `SLOT="unstable/fixes"`. No `system-icu` USE flag. `SLOT="beta/fixes"` (sub-slot: see below), no keywords (accept it with `**`) until 160 is the Early Stable. |
| `www-client/chromium-common-2` | the launcher script and `/etc/chromium/default` that every `www-client/chromium` slot uses, as `::gentoo` had it before removing it with its Chromium (2026-11-05). |
| `dev-libs/libxml2-2.15.4-r105` | `::gentoo`'s libxml2 2.15.4 plus the fixes Chromium carries for its bundled copy (`third_party/libxml/chromium/`) that upstream libxml2 and `::gentoo` don't have: heap overflows in comment parsing and URI escaping, trailing whitespace at the end of input, and the HTML serializer's escaping (`<` and `>` in URI attributes; text under a raw-text element such as `<script>` but inside a nested normal element was written unescaped). Chromium's ebuilds use the system libxml2, so this is where they get them. Not carried: Chromium's changes to libxml2's public structures (`tree.h`), which would break the ABI of every program that uses it. Also fixes for the libxml2 bugs upstream hasn't fixed yet that one reporter found in the reader, XSD/RelaxNG/Schematron validation, the parser reset, the writer and the save code (use-after-free, double free, NULL dereferences, leaks; CVE-2026-137067 to -137069 and -137072 to -137075 among them; issues 1163, 1164, 1175, 1176, 1208 to 1213 and 1215 to 1222): they don't change what Chromium does (see the ebuild), but protect the system's other users of libxml2. All the patches are `files/libxml2-2.15.4-llm-NN-*.patch` (`llm-NN-chromium-*` Chromium's, `llm-NN-sec-*` that reporter's), NN in apply order, so `libxml2-2.15.4-llm-*` can be copied to `/etc/portage/patches/dev-libs/libxml2/` for `::gentoo`'s libxml2 instead. `-r105` is above `::gentoo`'s revisions of 2.15.4 and below its next version; each patch goes once `::gentoo`'s libxml2 has it. |
| `dev-libs/libxslt-1.1.45-r105` | `::gentoo`'s libxslt 1.1.45-r1 plus the fixes Chromium carries for its bundled copy (`third_party/libxslt/chromium/` 0004-0013) that upstream libxslt and `::gentoo` don't have. Chromium's ebuilds use the system libxslt, so this is where they get them. They are `files/libxslt-1.1.45-llm-NN-*.patch`, NN in apply order, so `libxslt-1.1.45-llm-*` can be copied to `/etc/portage/patches/dev-libs/libxslt/` for `::gentoo`'s libxslt-1.1.45-r1 instead (its own CVE-2026-125350 patch, which is Chromium's 0008, keeps `::gentoo`'s name: `::gentoo`'s ebuild applies it). `-r105` is above `::gentoo`'s revisions of 1.1.45 and below its next version; each patch goes once `::gentoo`'s libxslt has it. |
| `dev-util/ragel-6.10:6` | Ragel 6 in slot 6, installed as `ragel-6`, for systems that keep `::gentoo`'s Ragel 7 (`::gentoo` has 6 and 7 both in slot 0). Chromium's ebuild regenerates HarfBuzz's state machines with Ragel 6 (HarfBuzz requires 6.10), and depends on `=dev-util/ragel-6.10*`, which either satisfies: `::gentoo`'s `dev-util/ragel-6.10` when that is installed, otherwise this slot (Portage installs it next to a Ragel 7, and prefers it on a system with no Ragel, as the overlay's repository priority is higher). |
| `dev-util/esbuild-0.28.2` | DevTools needs exactly this version. `::gentoo` stops at 0.27.3, and deps.gentoo.zip has no vendor tarball, so this uses `EGO_SUM`. |
| `dev-build/gn-0.2616`, `gn-0.2658` | 159 pins gn 0.2616, 160 needs 0.2658 (160.0.8195.3's `DEPS` pins 0.2660, two internal cleanups later). Pinned to the commits Chromium's `DEPS` uses, via git-r3, because there is no tarball and gitiles archives aren't reproducible. |
| `dev-lang/typescript:6.0.2` | TypeScript 6 (the JavaScript implementation: compiler, language server, JavaScript API) built from source the way upstream builds its npm package; `::gentoo`'s `dev-lang/typescript` installs the npm package's prebuilt bundles. DevTools' build uses its JavaScript API (`collect-ui-strings`). `lib*.d.ts`, `typesMap.json` and the localized messages are byte-identical to npm's; `typescript.d.ts` differs in formatting only (upstream formats it with dprint's prebuilt WebAssembly plugin). |
| `dev-lang/typescript:7.0.2` | TypeScript 7 (the Go compiler, `tsgo`) built from source, slotted per exact version beside `::gentoo`'s TypeScript 6. Upstream compiles all WebUI/DevTools TypeScript with a prebuilt `tsgo`. The output was verified byte-identical to upstream's binary across all ~17k TypeScript outputs. |
| `dev-util/crubit-1.98.1_p20261104`, `_p20261126`, and `1.99.0_p…`/`1.99.1_p…`/`1.100.0_p…` of each | One slot per version: each Chromium major pins its own Crubit commit (`CRUBIT_DATE`; 159: 20261104, 160: 20261126), built against Rust 1.98.1 (LLVM 22), or Rust 1.99.0, 1.99.1 or 1.100.0 (LLVM 23). Crubit's `cc_bindings_from_rs`, built from source against the selected `dev-lang/rust`. It links the compiler's own crates (the `rustc-dev` component): those `dev-lang/rust` installs with `USE=rustc-dev`, or, with only `USE=dist`, unpacked at build time from its dist tarball; nothing extra is installed. Since M153–156, default-on code (Blink's FontFormatCheck, the Web Bundle parser, …) is Rust that C++ reaches only through Crubit-generated bindings. |
| `dev-util/rollup:4.21.0` | The Rollup bundler built from source: its CLI (rollup's TypeScript plus the 17 npm packages its own build bundles in, each from its source, bundled with esbuild) and its JavaScript parser (Rust) as a native Node.js addon. Replaces `@rollup/wasm-node` (generated JavaScript and a prebuilt WebAssembly parser), used for WebUI bundling; chromium-bidi's own (newer) copy is replaced by the same one. WebUI bundles are byte-identical to the npm package's; the BiDi mapper only keeps a little more dead code. |
| `dev-util/chromium-node-modules:159`, `:160` | Generated files of the npm packages in Chromium's tarball and of the JavaScript libraries DevTools vendors, built from the packages' git sources, installed at the paths of the files they replace (`tree/`; Chromium copies them over, after checking versions in `VERSIONS`) or as inputs for Chromium's own rebuild steps (`build/`). Built once per Chromium major version. Build tools: terser (WebUI/Mojo minification), chromium-bidi's three rollup plugins (31 packages, incl. moment and lodash), WebUI's `postcss-selector-parser`, ts-proto's protoc plugin (bootstrapped: its committed, self-generated descriptors are regenerated and must reach a fixpoint), DevTools' build tools (cssnano's and svgo's generated packages, yargs and its family, js-yaml, uuid, esbuild's JavaScript API). Shipped code: zod and mitt (BiDi mapper), `@bufbuild/protobuf`'s ES modules, WebUI's lit and DevTools' lit (with lit's own rollup configs), and DevTools' acorn, CodeMirror 5 runmode, `diff_match_patch`, intl-messageformat, json5, marked, wasmparser, Puppeteer and Puppeteer Replay (with mitt, parsel, rxjs, urlpattern-polyfill), the 41 packages of `codemirror.next` (Lezer parsers regenerated from their grammars), and Lighthouse 13.6.0 (`lighthouse-dt-bundle.js`, the report renderer and generator, legacy-javascript) with the ~40 npm packages its build bundles and axe-core 4.13.0 (Lighthouse's accessibility engine, with the ~25 packages it bundles; emoji-regex's pattern made from Unicode's `emoji-test.txt`). |
| `dev-util/gnrt:158` (159 and 160 use it too) | Chromium's own `gnrt` (`tools/crates/gnrt`), which writes the `BUILD.gn` files of the vendored Rust crates; the Chromium ebuild runs `gnrt gen` instead of using the checked-in ones (all 269 come out byte-identical). Built from the Chromium tarball (only that directory is unpacked) without its crate downloader (`files/gnrt-156-no-download.patch`), which drops 137 of its 268 crates (HTTP, TLS). |
| `dev-util/chromium-rust-crates:159`, `:160` | The generated code and data of the vendored Rust crates, regenerated with their upstream generators at the commits the crates were published from, and installed at the paths of the files they replace (Chromium copies them over, after checking versions). syn's visitors, the Unicode tables of regex-syntax (ucd-generate), unicode-ident and unicode-width, RustFFT's SIMD butterflies, fontations' table code (read-fonts, write-fonts, skrifa), ICU4X's baked data and `icu_capi`'s generated FFI code, temporal_rs' time zone data and `zoneinfo64.res` (ICU's `genrb`). The generators' 229 crates are fetched; the rest of their lockfiles are stubs. |
| `dev-util/chromium-icu4x-datagen:159` (160 uses it too) | Chromium's own `icu4x_datagen` (`tools/crates/icu4x_datagen`), which writes the ICU4X baked data Chromium checks in since 159 (`third_party/rust/icu4x_data`); the Chromium ebuild runs it on CLDR, ICU's export data, Unicode's data, the tzdb and the segmenter's LSTM models instead of using the checked-in data (Linux's comes out byte-identical). Built from the Chromium tarball, without its downloader and without ICU4X's own compiled data (`files/chromium-icu4x-datagen-159-local-sources.patch`). |
| `dev-util/cddlconv` (slots `0.1.10`, `0.2.0`) | The CDDL-to-TypeScript/Zod converter from the WebDriver BiDi tooling, built from source, one slot per version: chromium-bidi's protocol types (157, 158: 0.2.0) and the `webdriver-bidi-protocol` types in `chromium-node-modules` (157, 158: 0.1.10) are each regenerated with the version that made them. |

All are **build-time only** (`BDEPEND`) for Chromium. `USE=ffmpeg-chromium` needs
`::gentoo`'s `media-video/ffmpeg-chromium:<major>` (157 and 158 since 2026-11-11; not tested with
this overlay's builds).

Only Google's official Linux Stable release (as released, from its tarball) is keyworded `amd64`,
and so are the versions of the packages above that it builds with; everything else is `~amd64`,
including our builds with fixes beyond Google's release (sub-slot `fixes`, below), except the Beta
(`SLOT="beta"`) and the builds of the next major before its Beta (Canary: `SLOT="canary"`, Dev: `SLOT="unstable"`), which have no keywords, and the package versions
only they build with, which have none either (see
[`doc/chromium-maintenance.md`](doc/chromium-maintenance.md)). arm64 is `~arm64` (the unkeyworded builds aside): only amd64 has been built and tested.

The line-up (2026-12-08): Google's Linux Stable 159.0.8154.58 (`amd64`), which replaced
158.0.8127.107; Google's Early Stable 159.0.8154.59 (Windows and Mac; `~amd64`,
`159.0.8154.59_pre-r1`), kept until a newer Linux Stable or the next Early Stable replaces it; 159's bleeding-edge build, `159.0.8154.101_p2769_pre-r1`
(`stable/fixes`, `~amd64`); and the Beta, `160.0.8195.35_p978_pre` (`beta/fixes`, the bleeding edge of 160's branch, no keywords;
the Linux Beta is 160.0.8195.7).

Every ebuild here applies the overlay's own patches (build and system-library fixes, Manifest V2,
...). The builds that also carry upstream changes from after Google's release (its release branch
past the release, and upstream fixes the branch hasn't got yet) have the sub-slot `fixes`
(`SLOT="stable/fixes"`, `SLOT="beta/fixes"`, before the Beta `SLOT="unstable/fixes"`); the builds of Google's releases as released have no
sub-slot. `amd64` gets only Google's Linux Stable release; `~amd64` gets the newest builds with
those upstream fixes (of the Stable branch, or of the Early Stable's when Google has one of a
newer major). To keep only Google's releases on `~amd64`, without the fixes, mask the sub-slot in
`/etc/portage/package.mask`:

```
www-client/chromium:stable/fixes
```

`eclass/chromium-llm.eclass` is the Chromium build, shared by the `www-client/chromium` ebuilds;
each ebuild has only what is particular to its version: upstream's pins, its patch lists and the
fixes it carries. A change to the eclass must not change what the existing ebuilds do
(`scripts/chromium-ebuild-env/` checks that).

`eclass/cargo-stubs.eclass` keeps the Rust packages (`crubit`, `rollup`, `gnrt`, `chromium-rust-crates`) from fetching crates
that Linux never builds (winapi, windows-sys, wasi, …): it writes a stub with the same
name, version, checksum, dependencies and features in their place, which `compile_error!`s if
anything does build it. `scripts/cargo-unused-crates.py` lists the candidates from a `Cargo.lock`.

## Documentation

- [`doc/chromium.md`](doc/chromium.md): the Chromium ebuilds: build machine setup, changes from `::gentoo`, the 157
  and 158 differences, known issues.
- [`doc/chromium-generated-files.md`](doc/chromium-generated-files.md): what is regenerated, rebuilt from source, or used as is.
- [`doc/chromium-maintenance.md`](doc/chromium-maintenance.md): adding a new Chromium version, and checking it.
- [`doc/chromium-runtime-downloads.md`](doc/chromium-runtime-downloads.md): what Chromium downloads at runtime, and what the ebuild blocks.
- [`doc/crubit.md`](doc/crubit.md): notes on Crubit (the C++/Rust bindings generator).
- `scripts/chromium-delta/README.md`: upgrade patches for releases without a tarball yet.
- `scripts/chromium-ebuild-env/README.md`: checking that an eclass change leaves the existing
  ebuilds alone.
- `scripts/chromium-tests/README.md`: checks for a Chromium build.

## Metadata

No package lists a maintainer: the `::gentoo` ones' Gentoo maintainers were removed, since
they don't maintain this overlay. Add yourself if you like. The generated AppStream data uses upstream
Chromium's contact and bug-report URL instead of Gentoo's. `metadata/md5-cache` isn't tracked in git; Portage
regenerates it (or run `egencache`).
