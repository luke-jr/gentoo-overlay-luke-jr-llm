# Chromium: maintenance

How a new Chromium version gets into this overlay, and how it is checked. This is the procedure 157
was added with (and 156 updated from .12 to .47).

## Which version, which slot

- **Channel, `SLOT` and `KEYWORDS`:** look the version up for Linux, e.g.
  `https://chromiumdash.appspot.com/fetch_releases?channel=Stable&platform=Linux`. The `SLOT` is
  the channel, as in `::gentoo`: `stable`, `beta`, `unstable` (dev) or `canary`. It is not just a label: it
  decides the install directory (`chromium-browser-<slot>`), the profile directory and the channel
  the browser reports. `KEYWORDS` say how far along the version is:
  - Stable for Linux: `SLOT="stable"`, `KEYWORDS="amd64 ~arm64"`: only Google's official Linux
    release, as a plain ebuild from that release's own tarball. Our builds with fixes beyond
    Google's release (sub-slot `fixes`: the bleeding-edge `_p<N>` below, carried fixes) stay
    `~amd64`, even on the Linux Stable branch. The overlay packages it builds with, at the
    versions it uses, get `amd64` too (check with
    `ACCEPT_KEYWORDS=amd64 emerge -pe --with-bdeps=y =www-client/chromium-<version>` and no
    `package.accept_keywords`);
  - Google's "Early Stable" (Windows and Mac first, to some users): `SLOT="stable"`,
    `KEYWORDS="~amd64 ~arm64"`. Like any official release without a tarball (Google often
    publishes none for Early Stable), it is a `<tag>_pre` built from the newest tarball of its major
    (below); it replaces the previous Early Stable's ebuild when Google releases it. When Google
    releases the major for Linux Stable, the Linux release's ebuild (from its tarball) gets `amd64`;
    when Linux's version differs from the Early Stable's (158.0.8127.36 for Linux, 158.0.8127.37
    for Windows and Mac), the Linux one is added with `amd64` and the Early Stable's stays,
    `~amd64`, so that its users aren't pushed to downgrade, until a newer Linux Stable or the
    next Early Stable replaces it (159.0.8154.14 replaced 158.0.8127.37-r2: its users upgrade
    instead). Same slot, so installed copies keep their profile. Google names its Early Stable
    (and Stable) as a pair, e.g. 160.0.8195.19/.20: the second is the first plus only its VERSION
    commit, both go to Windows and Mac alike, and Linux Stable gets the first. The ebuild is the
    first (since 160.0.8195.19; 158's and 159's were the second, which left them one revision off
    the Linux release when Google promoted them);
  - Beta for Linux: `SLOT="beta"`, no `KEYWORDS` (it is accepted only explicitly, with `**`):
    the newest Linux Beta, as a bleeding-edge build of its branch (since 2026-11-04), so that the
    next major is ported before it reaches Early Stable. It replaces the previous Beta, and gets
    `~amd64 ~arm64` when it becomes Early Stable. When the Linux Beta is the same version as
    Google's Early Stable (e.g. 158.0.8127.18), there is one plain ebuild, as Early Stable
    (`SLOT="stable"`), and no Beta one until the Linux Beta moves to another version
    (160.0.8195.19 was both from 2026-12-09 to 2026-12-16; 159 was both from 2026-11-18).
  - The next major before it is the Linux Beta: no `KEYWORDS`, and the slot of the Linux channel
    the version comes from: Canary (`SLOT="canary"`, e.g. 160.0.8191.0) or Dev
    (`SLOT="unstable"`, `::gentoo`'s name for Dev; e.g. 160.0.8171.0-r1). The newest Canary is
    the closest to what becomes the branch and the Beta, so the port follows it (Google's lite
    tarballs exist for Canary versions). After the branch point it is a bleeding-edge build of
    the new branch (`unstable/fixes`, as Linux Dev moves to the branch), and it moves to
    `SLOT="beta"` when the major becomes the Linux Beta. A pre-Beta major is not "beta":
    160.0.8171.0 was first added as `SLOT="beta"` and moved to `unstable` in -r1 (the slot
    decides the install and profile directories), then to 160.0.8191.0 (`canary`), and at the branch
    point (2026-12-01) to 160.0.8195.3 (`unstable`), and with the branch's first security fix
    (2026-12-02) to 160.0.8195.3_p68 (`unstable/fixes`), and when 160.0.8195.7 became the Linux Beta
    (2026-12-02) to `beta/fixes` in 160.0.8195.3_p84-r2, then rebased on the Beta's tag and tarball as
    160.0.8195.7_p100.
  - The overlay package versions only an unkeyworded Chromium (Beta, Dev or Canary) uses (e.g.
    160's `gn-0.2658`, `chromium-node-modules-160.1`, `chromium-rust-crates-160.2`,
    `chromium-icu4x-datagen-160.0` and the `crubit-*_p20261126` builds, until 160 became Early
    Stable) have no `KEYWORDS` either, and get `~amd64 ~arm64` with their Chromium: otherwise a user accepting `~amd64` for
    the Early Stable is upgraded to them for a Chromium they don't build.
  - The line-up (2026-12-17): Stable 159.0.8154.112 (`159.0.8154.112_pre`, `amd64`), which
    replaced 159.0.8154.107 (2026-12-15; it had replaced 159.0.8154.58);
    Early Stable 160.0.8195.44 (`160.0.8195.44`, official, `~amd64`, Windows and Mac with
    .45, since 2026-12-16), which replaced 160.0.8195.19 (2026-12-09; masked since 2026-12-15 for
    lacking 65 of 159.0.8154.107's security fixes; it had replaced 159.0.8154.59);
    the bleeding edge 160.0.8195.83_p1998_pre-r1 (`stable/fixes`; `beta/fixes` from 2026-12-02, before
    that `unstable/fixes`, and 160.0.8191.0, `canary`, until the branch point); the Beta
    161.0.8219.15_p864_pre (`beta/fixes`: the bleeding edge of 161's branch; the Linux Beta is
    161.0.8219.4, since 2026-12-16).
  - A tarball Google's bucket lacks: chromium-linux-tarballs' (the one `::gentoo` uses,
    `chromium-<version>-linux.tar.xz` on GitHub, with a `.hashes` file) is the same content;
    an ebuild sets `CHROMIUM_TARBALL_SOURCE="linux-tarballs"` for it (159.0.8154.14_pre was
    built so, from .13's; 159.0.8154.34_pre had Google's lite tarball of .33, 159.0.8154.59_pre-r1
    .58's; 160.0.8195.19 was a plain ebuild from its own linux-tarballs tarball).
  - The bleeding edge (`<tag>_p<N>[_pre]`, sub-slot `fixes`): one only, of the Early Stable's
    major, `SLOT="stable/fixes"`, `~amd64 ~arm64`. The old major's bleeding edge is dropped
    when the next major becomes Early Stable (the newer branch gets every fix first; the old
    one relies on backports and never gets main-only fixes): 158's (158.0.8127.70_p1961_pre)
    went when 159.0.8154.13/.14 became Early Stable, and 159's, until then the Beta's
    (`beta/fixes`, unkeyworded), moved to `stable/fixes`; 159's (159.0.8154.101_p2848_pre) went
    when 160.0.8195.19/.20 became Early Stable (2026-12-09), and 160's moved to `stable/fixes`.
    Before dropping the old one, check that the new one has every fix the old one has: the old
    branch's cherry-picks from main after the new branch point (each merged to the new branch,
    or carried), the old V8 and Dawn branches' (in the new ones), and the old one's carries.
  `arm64` stays `~arm64`: nobody has built or run it.
- **Vulnerable releases:** a version is masked in `profiles/package.mask` only for serious,
  known vulnerabilities, i.e. when it lacks, from an unmasked official Stable or Early Stable:
  - a fix that drove a release: one Google shipped an out-of-band (off-cycle) Stable or Early
    Stable update for (typically one or two fixes, often exploited in the wild), whatever its
    rating; or
  - a fix Google rates Critical, or one for a vulnerability exploited in the wild, in any
    release.

  Releases are either scheduled (Google's weekly updates, milestone promotions) or driven by one
  specific fix, rarely two or three: a driven release with only those fixes was driven by all of
  them; one with more fixes was driven by the one(s) the post calls out (e.g. an exploit in the
  wild) or gives as the reason for the release, not by the rest; when that is unclear, ask. Every other fix, of a scheduled release or riding
  along in a driven one, masks nothing unless it is Critical or exploited in the wild.

  Never ahead of the facts: a release whose CVE list Google hasn't published yet masks nothing
  until the list shows such fixes (159.0.8154.58, 159's promotion, didn't mask 158 on the day).
  The comment lists the CVEs. This applies to an official release kept as a plain ebuild (e.g.
  Early Stable after a Stable update of the previous major), a superseded bleeding-edge build and
  an older major alike: e.g. `<…-157.0.8103.78`, and the 158 bleeding-edge builds older than
  158.0.8127.37's branch position (one `=…-<tag>*` per older tag; Portage's `*` matches whole
  version components, so `.2*` doesn't cover `.22`; exact atoms for the builds of the tag in use).
  Fixes the official releases lack too don't mask anything, unless they are severe enough to mask
  the newest official Stable or Early Stable as well. Masks stay after the ebuilds are gone, so
  that Portage keeps reporting installed copies.
- **Source:** Google's official "lite" tarball,
  `https://commondatastorage.googleapis.com/chromium-browser-official/chromium-<version>-lite.tar.xz`;
  check it against the `.hashes` file next to it. For a version without a tarball yet, or for fixes
  made on the release branch after a tag, `scripts/chromium-delta/README.md` describes the upgrade
  patches (the security fixes on the branch are included).

## A new major version

1. **Start from the previous ebuild:** copy it, and set `SLOT` (above). An ebuild has only its
   version's pins and lists (patches, carried fixes, extra bundled sources); the build is in
   `eclass/chromium-llm.eclass` (see "Changing the eclass" below).
2. **Patches:** copy `files/chromium-patches-<previous>/` to `files/chromium-patches-<major>/`
   (with `cp -a`: see "Files shared between versions" below), and check every patch (the Gentoo patchset, copium's selection, and the overlay's own
   `files/chromium-*.patch`) against the new tree:
   - one that no longer applies is rebased (as `chromium-<major>-<name>.patch` when it differs);
   - one that reverse-applies is upstream now, and is dropped;
   - one whose purpose upstream now serves another way is dropped too (157: the terms dialog patch).
   Note why in the commit.
3. **Pins:** read them from the new tree, as upstream's `DEPS` and scripts give them:
   - `GN_MIN_VER` and `dev-build/gn` at the revision `DEPS` uses;
   - `CRUBIT_DATE`: the commit date of `CRUBIT_REVISION` in `tools/rust/update_rust.py`, with a new
     `dev-util/crubit-<Rust version>_p<date>` (one slot per version);
   - Khronos registries, Vulkan-Headers and Vulkan-Docs at `DEPS`' revisions;
   - `cddlconv`: the version chromium-bidi's checked-in protocol types name;
   - Unicode versions of the tables that are regenerated (HarfBuzz, ICU, RE2, …);
   - `ESBUILD_VER`, `TSGO_VER`, `DEVTOOLS_TS_VER`, `ROLLUP_VER`, `NODE_VER`.
4. **Per-major packages:** `dev-util/gnrt:<major>` (from the new tarball's `tools/crates/gnrt`),
   `dev-util/chromium-rust-crates:<major>` (the vendored crates' generators at the commits the crates
   were published from, per `.cargo_vcs_info.json`) and `dev-util/chromium-node-modules:<major>` (the
   npm packages whose generated files are replaced, at the versions in the tree, from their git
   sources: npm's `gitHead`, or the release tag).
5. **Bundled sources:** a new `third_party` directory the build uses must be added to `keeplibs`,
   or the unbundling deletes it (157: `third_party/sframe`). When the build stops on a missing input,
   `ninja -C out/Release -t inputs chrome chromedriver chrome_sandbox` lists every input of the
   targets, so all missing ones can be found at once.
   Headers aren't among those inputs (ninja learns them from the compiler's depfiles), and a
   missing header can fall back silently to another of that name later on the include path: also
   list the tarball's headers missing from the unbundled tree, and check those the previous
   major's tree has (161: TFLite's hand-written include shims, under a nested `third_party`
   directory, made code compile against the old TFLite's headers instead of LiteRT's).
6. **Generated files:** new generated files in the tarball are classified with
   `scripts/chromium-delta/tarball-generated.py`; new checked-in generated sources need a
   regeneration step and a pattern in `chromium_regenerated_outputs`, or an entry in
   `doc/chromium-generated-files.md`'s exceptions.
7. **npm keep list:** `files/chromium-<major>-node-modules.txt` starts as a symlink to the previous
   version's. After the first successful build, regenerate it with
   `scripts/chromium-node-modules-used.py` (in `out/Release`, with the tarball's npm packages
   restored in the tree; see its usage), and replace the symlink only if the list changed.

### Files shared between versions

A per-major file (in `files/`, named or placed by major) that is the same as an older major's is a
relative symlink to the oldest copy, not a second copy (Portage's `FILESDIR` points at the
repository's `files/`, so the links resolve). That includes a file that differs only in comments
(or a patch's description): its comments are made to fit all the versions. A file that changes for
the new major replaces its symlink. When the oldest major is dropped, move each of its files that
newer majors link to into the oldest of those, and point the other links there.

### Dropping a version

When a `www-client/chromium` ebuild goes (an old major, or a port that moves to a newer build),
the same change drops the versions of the packages it builds with that no remaining ebuild uses:
`dev-util/crubit-*_p<date>` (each Chromium depends on its own `CRUBIT_DATE` exactly), a
`dev-build/gn` only its `GN_MIN_VER` needed, and a per-major `dev-util/gnrt`,
`chromium-rust-crates`, `chromium-node-modules` or `chromium-icu4x-datagen` version; then
regenerate their `Manifest`s and `git grep` for leftover mentions. (160.0.8171.0's and
160.0.8191.0's Crubit builds and gn 0.2627 stayed behind until 2026-12-01.)

## A new release of the same major

This is how 156 went from .47 to .78_pre (on the .73 tarball).

1. **Rename the ebuild** (keep the `SLOT`, unless the release changed channel), and replace the
   tarball's line in the `Manifest` (check the tarball against its `.hashes` first).
2. **Fixes after the release:** Google tags every candidate build on the release branch
   (`refs/tags/<version>`, in the branch's log), but publishes a tarball only for releases. When
   the version has no tarball, build it as a `_pre` ebuild (`CHROMIUM_TARBALL_PV` = the newest
   tarball's version): an upgrade patch `files/chromium-<tarball>-to-<tag>.patch` made with
   `scripts/chromium-delta` (its README), which also sets `chrome/VERSION` and the version stamps
   to the tag's. The versions (Portage sorts them in this order):
   - `<tag>_pre`: Google's release, no tarball yet;
   - `<tag>`: Google's release, from its tarball;
   - `<tag>_p<N>_pre`: the bleeding edge, the newest tag plus every later change of the branch
     up to `refs/branch-heads/<build>@{#N}` (translations and profiles left out) and the carried
     fixes not on the branch yet, without the tag's tarball;
   - `<tag>_p<N>`: the same on the tag's tarball, when it comes out.
   A newer branch position is a new `_p<N>`; a change to the carried fixes alone is a `-r`
   bump. The bleeding edge always sorts above the official release of its tag: when it keeps
   nothing of the branch after the tag but carries fixes, N is the tag's own position (a
   `<tag>_pre` would have the version of the official release, which lacks those fixes); only
   with neither (a Beta just rebased to a new tag) is it `<tag>_pre`. Check that every patched file is
   byte-identical to its version at the tag; a blobless git fetch is more reliable for that than
   Gitiles, which often times out.
3. **Other fixes** carried for this major (e.g. `chromium-156-cve-2026-110914.patch`): look for
   them in the new tag's log; drop the ones it has, and update the date in the others' headers.
4. **Per-major packages:** compare the two tarballs' files (hash each file of both). If the vendored
   Rust crates (`third_party/rust`), the npm packages (`third_party/node`, DevTools'
   `node_modules` and `front_end/third_party`) and `tools/crates` are unchanged, `gnrt`,
   `chromium-rust-crates` and `chromium-node-modules` stay as they are.
5. Build and check as below.

## Changing the eclass

`eclass/chromium-llm.eclass` is shared by every `www-client/chromium` ebuild in the tree, the
older versions too. When a new version needs the build to change:

- If it's data (a patch, a pin, a bundled source to keep), it goes in the new ebuild.
- If it's code, it must not change what the existing ebuilds do. Make it opt-in: a variable,
  array or function the existing ebuilds don't set, whose default is the old behaviour (as
  `HB_UCD_FILES`, `CHROMIUM_KEEPLIBS` and `chromium_crubit_rustfmt` are for 157). The eclass's
  description lists them.
- Check it with `scripts/chromium-ebuild-env/`: snapshots of every ebuild before and after the
  change must not differ for the ebuilds the change isn't meant for.

When an old version is dropped, the opt-ins that only it needed can be folded in.

## Building and checking

- Build offline (nothing may be downloaded during the build), with the flags you use, and with
  `NINJAOPTS="-k 0"` so one failure doesn't hide the next.
- `scripts/chromium-tests/` has the checks: that every checked-in generated file the ebuild moved
  aside was made again, and runtime checks of the installed browser (components, DevTools, WebDriver
  BiDi, WebGL, the "Restore pages?" fix). Compare their results with the previous version's.
- Update `doc/chromium.md` (the per-version differences) and the package table in `README.md`.
