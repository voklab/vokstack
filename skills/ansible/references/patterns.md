# Patterns

## A module instead of shell steps

```yaml
- name: Allow the service port
  ansible.posix.firewalld:
    port: "{{ example_role_port }}/tcp"
    permanent: true
    immediate: true
    state: enabled
```

Not three `command` tasks that query, add, and reload.

## Use a registered result where it is needed

```yaml
- name: Read the active profile
  ansible.builtin.command: tuned-adm active
  register: tuned_active
  changed_when: false
  check_mode: false

- name: Set the profile
  ansible.builtin.command: "tuned-adm profile {{ example_role_profile }}"
  when: example_role_profile not in tuned_active.stdout
  changed_when: true
```

No `set_fact` in between, and no `assert` before the second task: the condition sits on
the task it guards.

## Shape a value inline

```yaml
- name: Configure the upstream
  ansible.builtin.template:
    src: upstream.conf.j2
    dest: "{{ example_role_conf_dir }}/upstream.conf"
    mode: "0644"
  vars:
    upstream_port: "{{ example_role_tls | bool | ternary(443, 80) }}"
    upstream_hosts: "{{ example_role_backends | map(attribute='fqdn') | sort }}"
  notify: Reload example
```

## A secret in a command

```yaml
- name: Run the import
  ansible.builtin.command:
    cmd: "{{ example_role_import_bin }} --user {{ example_role_db_user }}"
    stdin: "{{ lookup('ansible.builtin.template', 'import.sql.j2') }}"
  environment:
    DB_PASSWORD: "{{ example_role_db_password }}"
  no_log: true
  diff: false
  changed_when: true
```

## Inputs asserted once, at the top

```yaml
- name: Check inputs
  ansible.builtin.assert:
    that:
      - example_hosts | length > 0
      - example_target in example_servers
    fail_msg: "Required: example_hosts, example_target (prod|test)"
    quiet: true
```
