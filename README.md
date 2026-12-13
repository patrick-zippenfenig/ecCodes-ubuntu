# ecCodes Ubuntu Packages

Prebuilt [ECMWF ecCodes](https://github.com/ecmwf/eccodes) packages for Ubuntu `22.04 (jammy)`, `24.04 (noble)` and `26.04 (resolute)` available via APT repository. Supports `amd64` and `arm64`.

The prebuilt ecCodes packages are used to get the latest ECMWF ecCodes library for the open source weather api https://open-meteo.com.

```bash
curl -L https://patrick-zippenfenig.github.io/ecCodes-ubuntu/public.key | sudo gpg --dearmor -o /etc/apt/trusted.gpg.d/ecCodes-ubuntu.gpg > /dev/null
echo "deb https://patrick-zippenfenig.github.io/ecCodes-ubuntu/ jammy main" | sudo tee /etc/apt/sources.list.d/ecCodes-ubuntu.list

sudo apt update
sudo apt install libeccodes0
```

Note: Make sure to select `jammy`, `noble` or `resolute` above.

Only one `libeccodes0` package is available that contains development header, GRIB tables and binaries like `grib_ls`. On the official Ubuntu ecCodes distribution they split between `libeccodes0`, `libeccodes-dev`, `libeccodes-data`, `libeccodes-tools` and `libeccodes-doc`. 


## Contributing

The ecCodes packages are built using GitHub Actions and the workflow is available [here](.github/workflows/build.yml). Each Ubuntu release is built in its own Docker container on a native GitHub-hosted runner: `ubuntu-24.04` for `amd64` and `ubuntu-24.04-arm` for `arm64`. No QEMU emulation is required. Each package is installed and checked in a fresh container before publishing. Packages are built using [FPM](https://github.com/jordansissel/fpm) and deployed as an APT repository directly on GitHub pages.

To build a new version, a new tag (like `2.30.0`) must be pushed to this repository to trigger the workflow.

New architectures and distributions can be added on request. Please open an issue ticket.

Contributions welcome!


## License

MIT