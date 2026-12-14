# Install ecCodes with cloud-init

[All automation guides](../README.md#automated-deployments)

Use this as the user-data for a **new Ubuntu 24.04 (`noble`) instance** on
`amd64` or `arm64`. For Ubuntu 22.04 or 26.04, change `Suites: noble` to
`Suites: jammy` or `Suites: resolute`, respectively, before launching it.

Save as `user-data.yml`:

```yaml
#cloud-config
write_files:
  # Public key also available at https://patrick-zippenfenig.github.io/ecCodes-ubuntu/public.key
  - path: /etc/apt/keyrings/ecCodes-ubuntu.asc
    owner: root:root
    permissions: '0644'
    content: |
      -----BEGIN PGP PUBLIC KEY BLOCK-----

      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
      qERUR3/FMTr1eu3T8qSoXRoIBdrAX326
      =gHwA
      -----END PGP PUBLIC KEY BLOCK-----
  - path: /etc/apt/sources.list.d/ecCodes-ubuntu.sources
    owner: root:root
    permissions: '0644'
    content: |
      Types: deb
      URIs: https://patrick-zippenfenig.github.io/ecCodes-ubuntu/
      Suites: noble
      Components: main
      Signed-By: /etc/apt/keyrings/ecCodes-ubuntu.asc

package_update: true
packages:
  - libeccodes0
  - libeccodes-tools
```

Pass this file through your cloud provider's user-data option when creating the
instance. On a machine with cloud-init installed, validate it first:

```bash
cloud-init schema --config-file user-data.yml
```

After boot, check completion on the instance:

```bash
sudo cloud-init status --wait
```
