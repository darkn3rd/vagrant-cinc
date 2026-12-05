# vagrant-cinc

A Vagrant plugin that adds two provisioners for [Cinc Client](https://cinc.sh/docs/client/), the free distribution of Chef Infra Client:

| Provisioner   | Works like                                                                                   | Runs                           |
| ------------- | -------------------------------------------------------------------------------------------- | ------------------------------ |
| `cinc_zero`   | [`chef_zero`](https://developer.hashicorp.com/vagrant/docs/provisioning/chef_zero)           | `cinc-client --local-mode`     |
| `cinc_client` | [`chef_client`](https://developer.hashicorp.com/vagrant/docs/provisioning/chef_client)       | `cinc-client` against a server |

Both take the same options as the Chef provisioners they mirror, including the [common Chef options](https://developer.hashicorp.com/vagrant/docs/provisioning/chef_common). Switching an existing Vagrantfile is usually a matter of renaming `chef_zero` to `cinc_zero`.

## Why this plugin exists

Vagrant's built-in Chef provisioners cannot use Cinc. Since Vagrant 2.2.19 (2021), the post-install check looks only for `/opt/chef/bin/chef-client`. It ignores `product`, `binary_path` and `omnibus_url`. So Cinc installs correctly, then Vagrant reports that it "could not detect Chef on the guest" and stops. The Windows check fails the same way: it looks for `Chef` in the version banner, and Cinc prints `Cinc Client`.

The bug is tracked in [hashicorp/vagrant#12587](https://github.com/hashicorp/vagrant/issues/12587). The usual workaround is a shell provisioner that symlinks `/opt/cinc` to `/opt/chef`. A fix PR was closed by a bot and never merged.

This plugin builds on Vagrant's own Chef provisioner classes, so option names and behavior stay the same. It replaces only the parts that assume Chef:

- **Install:** Cinc's omnitruck installer at `https://omnitruck.cinc.sh`, product `cinc`.
- **Detect:** checks for `cinc-client` in the product's bin directory, or in `binary_path` if you set one.
- **Run:** calls `cinc-client` directly, not the `chef-client` compatibility wrapper.
- **Paths:** uses Cinc's default paths on the guest.

## Installation

```bash
vagrant plugin install vagrant-cinc
```

To install from a checkout, build the gem and install it into Vagrant:

```bash
make install
```

## Usage

### cinc_zero

```ruby
Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-24.04"

  config.vm.provision "cinc_zero" do |cinc|
    cinc.cookbooks_path = "cookbooks"
    cinc.data_bags_path = "data_bags"
    cinc.nodes_path     = "nodes"
    cinc.roles_path     = "roles"
    cinc.add_recipe "apache"
    cinc.json = { "apache" => { "listen" => ["*:80"] } }
  end
end
```

`examples/cinc_zero` has a small working example.

### cinc_client

```ruby
config.vm.provision "cinc_client" do |cinc|
  cinc.chef_server_url        = "https://cinc-server.example.com/organizations/acme"
  cinc.validation_key_path    = "validation.pem"
  cinc.validation_client_name = "acme-validator"
  cinc.add_role "web"
end
```

The option names keep the `chef_` prefix (`chef_server_url`), as in `chef_client`. Cinc Client talks to any Chef-compatible server.

## Options

Every option from [chef_zero](https://developer.hashicorp.com/vagrant/docs/provisioning/chef_zero), [chef_client](https://developer.hashicorp.com/vagrant/docs/provisioning/chef_client) and the [common options](https://developer.hashicorp.com/vagrant/docs/provisioning/chef_common) is accepted. Only these defaults differ:

| Option / guest path        | Chef provisioners          | Cinc provisioners                                                      |
| -------------------------- | -------------------------- | ---------------------------------------------------------------------- |
| `product`                  | `chef`                     | `cinc` (`cinc-workstation` is also accepted)                           |
| `omnibus_url`              | `https://omnitruck.chef.io`| `https://omnitruck.cinc.sh`                                            |
| `binary_path`              | unset (uses `PATH`)        | unset; Cinc is looked for in `/opt/<product>/bin`, or `C:/cinc-project/<product>/bin` on Windows |
| `provisioning_path`        | `/tmp/vagrant-chef`        | `/tmp/vagrant-cinc` (`C:/vagrant-cinc`)                                |
| `file_cache_path`          | `/var/chef/cache`          | `/var/cinc/cache` (`C:/cinc-project/cache`)                            |
| `file_backup_path`         | `/var/chef/backup`         | `/var/cinc/backup` (`C:/cinc-project/backup`)                          |
| `client_key_path` (client) | `/etc/chef/client.pem`     | `/etc/cinc/client.pem` (`C:/cinc-project/client.pem`)                  |

`install`, `version`, `channel`, `installer_download_path`, `attempts`, `arguments`, `binary_env`, `log_level`, `json`, `run_list`, `custom_config_path` and the rest behave as they do for Chef.

## Supported guests

| Guest                 | Install                                          | Detect |
| --------------------- | ------------------------------------------------ | ------ |
| Linux                 | `install.sh`; curl is installed first if missing (apt, dnf, yum, zypper, apk) | yes |
| FreeBSD, macOS        | `install.sh`                                     | yes    |
| Windows (WinRM)       | `install.ps1`                                    | yes    |

On other guests, install Cinc yourself and set `install = false`.

## Known limitations

- `delete_node` and `delete_client` on `cinc_client` run `knife` on the guest, as `chef_client` does. Cinc Client packages do not include `knife`, so these cleanups fail unless the guest has Cinc Workstation.
- `chef_solo` and `chef_apply` have no Cinc equivalents yet.
- The plugin loads Vagrant's chef provisioner code from the running Vagrant. It is tested against Vagrant 2.4.9. A future Vagrant release that restructures that code could break it.

## Development

The Makefile does the work. Every target also has a [mise](https://mise.jdx.dev) task of the same name that runs it, so `make test` and `mise run test` are the same. `mise tasks` lists them all.

`mise run deps` installs Vagrant, Ruby and the GitHub CLI with Homebrew if they're missing. `mise run versions` prints the versions in use.

| Target           | What it does                                                    |
| ---------------- | --------------------------------------------------------------- |
| `test`           | Run the unit tests                                              |
| `integration`    | Run the integration tests on a VM                               |
| `build`          | Build the gem into `pkg/`                                       |
| `install`        | Build the gem and install it into Vagrant                       |
| `uninstall`      | Remove the plugin from Vagrant                                  |
| `clean`          | Delete `pkg/`                                                   |
| `check-release`  | Check that the tree is clean and pushed, and the version is new |
| `publish`        | Push the gem to RubyGems (asks for an MFA code)                 |
| `tag`            | Create and push the `v<version>` tag                            |
| `github-release` | Create the GitHub release with the gem attached                 |
| `release`        | `check-release`, `test`, `publish`, `tag`, `github-release`     |

To release, bump `VERSION` in `lib/vagrant-cinc/version.rb`, update `CHANGELOG.md`, commit and push, then run `make release`.

### Tests

Both suites run on the Ruby and gems bundled with an installed Vagrant. That way they test against the exact chef provisioner code the plugin extends. The first run installs rspec into `vendor/gems`. If Vagrant is not in `/opt/vagrant`, set `VAGRANT_EMBEDDED` to its `embedded` directory.

**Unit tests** (`spec/unit`, `make test`) take a second and need no VM. They cover config defaults and validation, the install, detect and run commands, and the provisioner logic against a fake guest.

**Integration tests** (`spec/integration`, `make integration`) boot a VM with the fixture in `spec/integration/fixture` and run the real `vagrant` command against it. They check that:

- the first `up` installs Cinc and converges
- the recipe ran under Cinc Client and received the provisioner's `json`
- provisioning again detects the existing install instead of reinstalling
- a pinned `version` matching the installed one is accepted
- `install = false` skips installing and detecting

These settings choose the VM:

| Variable             | Default          | Purpose                                                  |
| -------------------- | ---------------- | -------------------------------------------------------- |
| `BOX`                | `hako/debian-13` | Box to test                                              |
| `PROVIDER`           | `virtualbox`     | Provider to boot it with                                 |
| `SYNCED_FOLDER_TYPE` | provider default | For example `rsync`, for boxes without shared folders    |
| `KEEP_VM`            | unset            | Set it to keep the VM after the run, for debugging       |

```bash
BOX=hako/almalinux-10 make integration
```

The VM is destroyed before and after the run. Vagrant's output for each step goes to `tmp/integration/<box>.log`.

To try the plugin against a real VM without installing it, run Vagrant in `examples/cinc_zero`. That Vagrantfile loads the plugin from this checkout:

```bash
cd examples/cinc_zero && vagrant up
```

## License

MIT. See [LICENSE](LICENSE).
