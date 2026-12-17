# example_role

Configures the example service on RHEL hosts. Runs on the target hosts with `become: true`. The hosts are the members of inventory group `targets`.

## What it does

1. Installs the packages.
2. Sets the configured keys in the config file.
3. Enables the service, restarts it on change, verifies it answers.

## Variables

Required, set by the playbook (play `vars:` or `add_host`):

| Variable | Description |
|---|---|
| `example_role_server` | server FQDN, no default |

Optional:

| Variable | Default |
|---|---|
| `example_role_packages` | example |
| `example_role_settings` | `server`, `enabled` |
| `example_role_cfg`, `example_role_service`, `example_role_verify_bin` | paths |

## Example

```yaml
- name: Configure the example service
  hosts: targets
  become: true
  gather_facts: true
  vars:
    example_role_server: <server>.example.invalid
  roles:
    - example_role
```

## Usage

Via `onboard.yml` from the example_provisioning repository (https://<git-host>/<group>/example_provisioning).

```bash
ansible-playbook onboard.yml -e example_hosts=<host>.example.invalid -e example_target=test --check --diff
ansible-playbook onboard.yml -e example_hosts=<host>.example.invalid -e example_target=test
```


