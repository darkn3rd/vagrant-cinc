require "vagrant"

module VagrantPlugins
  module Cinc
    class Plugin < Vagrant.plugin("2")
      name "cinc"
      description <<~DESC
        Provides the cinc_zero and cinc_client provisioners, which take the
        same options as chef_zero and chef_client but install, detect and run
        Cinc Client instead of Chef Infra Client.
      DESC

      def self.setup_i18n
        path = File.expand_path("../../locales/en.yml", __dir__)
        return if I18n.load_path.include?(path)

        I18n.load_path << path
        I18n.reload!
      end

      config(:cinc_zero, :provisioner) do
        setup_i18n
        require_relative "config/cinc_zero"
        Config::CincZero
      end

      config(:cinc_client, :provisioner) do
        setup_i18n
        require_relative "config/cinc_client"
        Config::CincClient
      end

      provisioner(:cinc_zero) do
        setup_i18n
        require_relative "provisioner/cinc_zero"
        Provisioner::CincZero
      end

      provisioner(:cinc_client) do
        setup_i18n
        require_relative "provisioner/cinc_client"
        Provisioner::CincClient
      end

      # Unix-like guests share one implementation: Cinc's omnitruck
      # install.sh handles the platform detection itself.
      [:linux, :freebsd, :darwin].each do |guest|
        guest_capability(guest, :cinc_installed) do
          require_relative "cap/unix/cinc_installed"
          Cap::Unix::CincInstalled
        end

        guest_capability(guest, :cinc_install) do
          require_relative "cap/unix/cinc_install"
          Cap::Unix::CincInstall
        end
      end

      guest_capability(:windows, :cinc_installed) do
        require_relative "cap/windows/cinc_installed"
        Cap::Windows::CincInstalled
      end

      guest_capability(:windows, :cinc_install) do
        require_relative "cap/windows/cinc_install"
        Cap::Windows::CincInstall
      end
    end
  end
end
