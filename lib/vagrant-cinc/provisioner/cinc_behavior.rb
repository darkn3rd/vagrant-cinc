require "shellwords"

require_relative "../command_builder"
require_relative "../errors"
require_relative "../installer"
require_relative "../paths"

module VagrantPlugins
  module Cinc
    module Provisioner
      # Mixed into the cinc provisioners. It replaces the parts of Vagrant's
      # chef provisioners that assume a Chef install: installing and
      # detecting the client, the binary name, default guest paths and the
      # command that runs the converge.
      module CincBehavior
        # cinc-client exits with this when a resource asked for a reboot.
        REBOOT_REQUESTED = 259

        # Overrides Chef::Provisioner::Base#install_chef.
        def install_chef
          return if !config.install

          @logger.info("Checking for Cinc installation...")
          Installer.new(@machine,
            product:       config.product,
            channel:       config.channel,
            version:       config.version,
            omnibus_url:   config.omnibus_url,
            bin_dir:       cinc_bin_dir,
            force:         config.install == :force,
            download_path: config.installer_download_path,
          ).ensure_installed
        end

        # The upstream provisioners ask for "chef-client" or "chef-solo";
        # map those to the cinc binaries in the cinc bin directory.
        def chef_binary_path(binary)
          File.join(cinc_bin_dir, binary.sub(/\Achef-/, "cinc-"))
        end

        def verify_binary(binary)
          if windows?
            quoted  = binary.gsub("'", "''")
            command = "if ((& '#{quoted}' --version) -Match 'Cinc') " \
              "{ exit 0 } else { exit 1 }"
          else
            command = "test -x #{binary.shellescape}"
          end

          @machine.communicate.sudo(command,
            error_class: CincError,
            error_key:   :binary_not_found,
            binary:      binary,
          )
        end

        # The bin directory of the cinc install: binary_path when set,
        # otherwise the product's default (/opt/cinc/bin, ...).
        def cinc_bin_dir
          config.binary_path || Paths.bin_dir(config.product, windows: windows?)
        end

        def guest_provisioning_path
          config.provisioning_path || Paths.provisioning_path(windows: windows?)
        end

        def guest_file_cache_path
          config.file_cache_path || Paths.file_cache_path(windows: windows?)
        end

        def guest_file_backup_path
          config.file_backup_path || Paths.file_backup_path(windows: windows?)
        end

        # Runs cinc-client until it converges, honoring config.attempts and
        # reboot requests (exit code 259), as the chef provisioners do.
        def run_cinc_client(local_mode: false)
          if config.run_list && config.run_list.empty?
            @machine.ui.warn(I18n.t("vagrant_cinc.run_list_empty"))
          end

          command = CommandBuilder.new(config,
            bin_dir:           cinc_bin_dir,
            provisioning_path: guest_provisioning_path,
            windows:           windows?,
            colored:           @machine.env.ui.color?,
            local_mode:        local_mode,
          ).command
          mode = local_mode ? "local mode" : "server mode"

          config.attempts.times do |attempt|
            loop do
              wait_for_guest(attempt)
              key = attempt.zero? ? "running" : "running_again"
              @machine.ui.info(I18n.t("vagrant_cinc.#{key}", mode: mode))

              status = execute_streaming(command)
              return if status == 0
              break if status != REBOOT_REQUESTED
            end
          end

          raise CincError, :no_convergence
        end

        private

        def wait_for_guest(attempt)
          if @machine.guest.capability?(:wait_for_reboot)
            @machine.guest.capability(:wait_for_reboot)
          elsif attempt > 0
            sleep 10
            @machine.communicate.wait_for_ready(@machine.config.vm.boot_timeout)
          end
        end

        def execute_streaming(command)
          opts = { error_check: false, elevated: true }
          @machine.communicate.sudo(command, opts) do |type, data|
            data = data.chomp
            next if data.empty?

            @machine.ui.info(data, color: type == :stdout ? :green : :red)
          end
        end
      end
    end
  end
end
