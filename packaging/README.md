# Ubuntu-style ecCodes packaging

The package boundaries, multiarch metadata, development dependencies and documentation layout are based on [Ubuntu's ecCodes source package](https://packages.ubuntu.com/source/resolute/eccodes), in particular its `debian/control`, `*.install`, `*.docs`, `*.examples` and `*.links` files. The upstream copyright information is retained in `debian/copyright`.

This repository builds the tagged upstream ECMWF source, rather than rebuilding Ubuntu's patched source package. It uses the five Ubuntu binary package names and file roles, with the repository's POSIX threading configuration. Fortran is enabled with each release's default GNU compiler; alternate compiler variants from newer Ubuntu packages are not built.

- `debian/rules` builds shared and static libraries with ecbuild, sets the ABI SONAME to `.so.0`, uses multiarch install paths, and fixes the upstream pkg-config prefix for those paths.
- `debian/libraries.cmake` gives static archives Ubuntu's `_static.a` names while preserving valid CMake exports. Runtime packages contain the real `.so.0` libraries; development packages contain the unversioned linker symlinks.
- Debhelper generates ELF dependencies, shared-library metadata and ldconfig triggers. `dh_missing --fail-missing` rejects unassigned installed files. Automatic debug packages are disabled so exactly five packages are produced. The changelog timestamp comes from the upstream tarball so common documentation remains identical across architectures.
- Documentation includes the HTML shipped in ECMWF's source tarball. The bundled jQuery file is replaced by a link to Ubuntu's `libjs-jquery` package.
- Ubuntu's data-package maintscript is retained to migrate older BUFR table symlinks to directories when upgrading existing distro packages.
- Data and documentation are `Architecture: all`; each build tests them, but only the AMD64 job uploads them to avoid duplicate release assets.
- Versions are `UPSTREAM-1~CODENAME`, which sort after the old `UPSTREAM~CODENAME` combined package. Versioned `Breaks` and `Replaces` let the four newly separate packages take ownership of its files.

AEC compression is built from checksum-pinned libaec 1.1.8 by `scripts/build-static-aec.sh`. Its tests run before ecCodes builds. The position-independent static library is embedded in the runtime, with its symbols hidden, and merged into `libeccodes_static.a` for development consumers. No system libaec is replaced or required directly by the ecCodes packages. The bundled license is included in `debian/copyright`. Updating libaec requires rebuilding and republishing ecCodes; Ubuntu's libaec updates do not update this embedded copy. The Autotools build supports Jammy's older CMake.

CI runs `scripts/build-packages.sh` in a native Ubuntu container, then `scripts/test-packages.sh` in a fresh container. The latter checks package identities, file ownership, SONAME, AEC encode/decode round trips through shared and static consumers, pkg-config and CMake consumers, Fortran modules, absence of dynamic libaec linkage and exported AEC symbols, and replacement of a fixture reproducing the legacy package's overlapping files and conflicts. It does not run the upstream ecCodes test suite, which downloads external test data.

`scripts/publish-packages.sh` adds all 24 release files (three architecture-dependent packages for each of two architectures, plus two architecture-independent packages, for each of three Ubuntu releases) to the signed APT repository using reprepro.

It uses `tree` to generate `index.html` directory listings with file sizes, omitting reprepro's internal `conf/` and `db/` directories.

The workflow deploys `repo/` with GitHub's official Pages artifact actions, waits for deployment success, then runs one `gh release create` command to create the tag, upload all packages, and publish the release. Existing releases are not updated. If GitHub CLI leaves a partial draft after a failed upload, delete that draft before retrying the release step.

Run `python3 scripts/release-notes.py 2.50.0` from the repository root to preview the ECMWF release notes. They link to the announcement, the upstream GitHub release and the commit comparison with the preceding stable ECMWF release. The notes list each PR’s title, author and link. The script identifies PRs by number in merge and squash commit titles, so custom titles can omit a PR. If GitHub cannot supply PR details, the list uses commit summaries instead.

Configure **Settings → Pages → Build and deployment → Source** as **GitHub Actions**. The `github-pages` environment must permit `main` for scheduled/manual runs and `*.*.*` tags for tag-triggered runs. The deployment job and its reusable-workflow caller grant `pages: write` and `id-token: write`; `contents: write` is used for releases. The site still includes the APT metadata and `.deb` files, uploaded as a deployment artifact. Existing `gh-pages` history is not rewritten.

The repository's **Protect published tags** ruleset blocks tag updates and deletions with no bypass actors. Tag creation remains allowed so `GITHUB_TOKEN` can create releases automatically. `.plumber.yaml` exempts only creation restrictions while retaining checks for tag updates and deletions. Checkouts disable credential persistence, the reusable workflow receives only `GPG_PRIVATE`, and `GH_TOKEN` is exposed only to the release step.

The **CI security** workflow runs Plumber on pull requests, pushes to `main`, and manual dispatch. It requires a score of 100 under this policy and uploads reports as the `plumber-report` artifact. Its token has only `contents: read` and `actions: read`; repository settings requiring administrator access may remain unverified. SARIF upload and public score publishing are disabled. Dependabot updates the pinned Plumber action in the existing grouped Actions PR.
