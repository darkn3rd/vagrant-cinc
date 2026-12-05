require_relative "../../omnitruck"

module VagrantPlugins
  module Cinc
    module Cap
      module Unix
        module CincInstall
          # Installs curl if the guest lacks it, using whichever package
          # manager is present.
          ENSURE_CURL = <<~SH.freeze
            if ! command -v curl >/dev/null 2>&1; then
              if command -v apt-get >/dev/null 2>&1; then
                apt-get update -qq && apt-get install -y -qq curl
              elif command -v dnf >/dev/null 2>&1; then
                dnf install -y -q curl
              elif command -v yum >/dev/null 2>&1; then
                yum install -y -q curl
              elif command -v zypper >/dev/null 2>&1; then
                zypper --non-interactive --quiet install curl
              elif command -v apk >/dev/null 2>&1; then
                apk add --no-cache curl
              elif command -v pkg >/dev/null 2>&1; then
                pkg install -y curl
              fi
            fi
          SH

          # @param options [Hash] :project, :channel, :version, :url,
          #   :download_path
          def self.cinc_install(machine, options)
            machine.communicate.sudo(ENSURE_CURL)
            machine.communicate.sudo(Omnitruck.sh_command(**options))
          end
        end
      end
    end
  end
end
