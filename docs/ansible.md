# Install ecCodes with Ansible

[All automation guides](../README.md#automated-deployments)

Save as `eccodes.yml`. Targets need Python and `python3-apt`.

```yaml
---
- name: Install ecCodes
  hosts: all
  become: true
  gather_facts: true

  tasks:
    - name: Check supported Ubuntu release and architecture
      ansible.builtin.assert:
        that:
          - ansible_facts['distribution'] == 'Ubuntu'
          - ansible_facts['distribution_release'] in ['jammy', 'noble', 'resolute']
          - ansible_facts['architecture'] in ['x86_64', 'aarch64']
        fail_msg: This repository supports Ubuntu jammy, noble and resolute on amd64 and arm64.

    - name: Create the APT keyring directory
      ansible.builtin.file:
        path: /etc/apt/keyrings
        state: directory
        owner: root
        group: root
        mode: '0755'

    - name: Install the repository signing key
      ansible.builtin.copy:
        # Public key also available at https://patrick-zippenfenig.github.io/ecCodes-ubuntu/public.key
        content: |
          -----BEGIN PGP PUBLIC KEY BLOCK-----

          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
          qERUR3/FMTr1eu3T8qSoXRoIBdrAX326
          =gHwA
          -----END PGP PUBLIC KEY BLOCK-----
        dest: /etc/apt/keyrings/ecCodes-ubuntu.asc
        owner: root
        group: root
        mode: '0644'

    - name: Configure the ecCodes repository
      ansible.builtin.copy:
        dest: /etc/apt/sources.list.d/ecCodes-ubuntu.sources
        owner: root
        group: root
        mode: '0644'
        content: |
          Types: deb
          URIs: https://patrick-zippenfenig.github.io/ecCodes-ubuntu/
          Suites: {{ ansible_facts['distribution_release'] }}
          Components: main
          Signed-By: /etc/apt/keyrings/ecCodes-ubuntu.asc

    - name: Remove files from previous installation instructions
      ansible.builtin.file:
        path: "{{ item }}"
        state: absent
      loop:
        - /etc/apt/sources.list.d/ecCodes-ubuntu.list
        - /etc/apt/trusted.gpg.d/ecCodes-ubuntu.gpg
        - /etc/apt/keyrings/ecCodes-ubuntu.gpg

    - name: Refresh APT metadata and install ecCodes
      ansible.builtin.apt:
        update_cache: true
        name:
          - libeccodes0
          - libeccodes-tools
        state: present
```

Run it against your inventory:

```bash
ansible-playbook -i inventory.ini eccodes.yml --ask-become-pass
```

Omit `--ask-become-pass` for passwordless sudo.
