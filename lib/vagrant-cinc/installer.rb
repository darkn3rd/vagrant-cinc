require_relative "errors"

module VagrantPlugins
  module Cinc
    # Checks for Cinc on the guest and installs it when needed, using the
    # cinc_installed and cinc_install guest capabilities.
    class Installer
      def initialize(machine, product:, channel:, version:, omnibus_url:,
                     bin_dir:, force: false, download_path: nil)
        @machine       = machine
        @product       = product
        @channel       = channel
        @version       = version
        @omnibus_url   = omnibus_url
        @bin_dir       = bin_dir
        @force         = force
        @download_path = download_path
      end

      def ensure_installed
        if !@machine.guest.capability?(:cinc_installed)
          @machine.ui.warn(I18n.t("vagrant_cinc.cant_detect"))
          return
        end

        if !@force && installed?
          @machine.ui.info(I18n.t("vagrant_cinc.already_installed",
            product: @product, version: @version))
          return
        end

        if !@machine.guest.capability?(:cinc_install)
          raise CincError, :install_unsupported
        end

        @machine.ui.detail(I18n.t("vagrant_cinc.installing",
          product: @product, version: @version))
        @machine.guest.capability(:cinc_install, {
          project:       @product,
          channel:       @channel,
          version:       @version,
          url:           @omnibus_url,
          download_path: @download_path,
        })

        if !installed?
          raise CincError.new(:install_failed,
            product: @product, bin_dir: @bin_dir)
        end
      end

      def installed?
        @machine.guest.capability(:cinc_installed, @product, @version, @bin_dir)
      end
    end
  end
end
