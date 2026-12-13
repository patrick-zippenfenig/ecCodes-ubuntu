# ecCodes Ubuntu Packages

Prebuilt [ECMWF ecCodes](https://github.com/ecmwf/eccodes) packages for Ubuntu `22.04 (jammy)`, `24.04 (noble)` and `26.04 (resolute)` available via APT repository. Supports `amd64` and `arm64`.

The prebuilt ecCodes packages are used to get the latest ECMWF ecCodes library for the open source weather api https://open-meteo.com.

```bash
curl -L https://patrick-zippenfenig.github.io/ecCodes-ubuntu/public.key | sudo gpg --dearmor -o /etc/apt/trusted.gpg.d/ecCodes-ubuntu.gpg > /dev/null
echo "deb https://patrick-zippenfenig.github.io/ecCodes-ubuntu/ jammy main" | sudo tee /etc/apt/sources.list.d/ecCodes-ubuntu.list

sudo apt update
sudo apt install libeccodes0 libeccodes-tools
```

Note: Make sure to select `jammy`, `noble` or `resolute` above.

Packages follow Ubuntu's split:

| Package | Contents | Architecture |
| --- | --- | --- |
| `libeccodes0` | Versioned C and Fortran shared libraries | `amd64`, `arm64` |
| `libeccodes-dev` | Headers, linker symlinks, static libraries, Fortran modules, CMake/pkg-config metadata, and examples | `amd64`, `arm64` |
| `libeccodes-data` | GRIB/BUFR definitions, tables, and sample messages | `all` |
| `libeccodes-tools` | Command-line tools such as `grib_ls` | `amd64`, `arm64` |
| `libeccodes-doc` | HTML API documentation and release notes | `all` |

`libeccodes0` automatically installs `libeccodes-data`. Install `libeccodes-dev` to compile applications and `libeccodes-doc` for documentation.

When upgrading from this repository's older combined `libeccodes0` package, explicitly install the packages you need. To retain all previously bundled components:

```bash
sudo apt install libeccodes0 libeccodes-dev libeccodes-data libeccodes-tools libeccodes-doc
```

The split packages use versioned `Breaks`/`Replaces` to transfer files from the older combined package. They no longer declare that `libeccodes0` provides or conflicts with the other four packages.


## Contributing

The ecCodes packages are built using GitHub Actions and the workflow is available [here](.github/workflows/build.yml). Each Ubuntu release is built in its own Docker container on a native GitHub-hosted runner: `ubuntu-24.04` for `amd64` and `ubuntu-24.04-arm` for `arm64`. No QEMU emulation is required. The five packages are built with Debian debhelper and `dpkg-buildpackage`, with shared-library dependencies generated inside the target Ubuntu release. CI checks fresh installation, C/Fortran consumers, and upgrades from the old combined package. Packages are published to GitHub Releases and a signed APT repository on GitHub Pages. Data and documentation packages are published once per Ubuntu release and shared by both architectures. See [packaging notes](packaging/README.md) for details.

The [upstream release workflow](.github/workflows/upstream-release.yml) checks `ecmwf/eccodes` daily at 05:23 UTC. When its latest stable release is newer than every stable release published here, it automatically builds and tests all six Ubuntu/architecture combinations, creates the matching tag and release assets, and publishes the APT repository. Drafts, prereleases, and versions already published here are skipped when selecting a new upstream version.

Releases use GitHub CLI, and Pages uses GitHub's official artifact deployment actions. This keeps new binaries out of `gh-pages` Git history. Pages must use **GitHub Actions** as its publishing source, and the `github-pages` environment must allow `main` and version tags. See the [packaging notes](packaging/README.md) for deployment details.

New architectures and distributions can be added on request. Please open an issue ticket.

Contributions welcome!


## License

MIT
