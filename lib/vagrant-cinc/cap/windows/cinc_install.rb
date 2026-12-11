require_relative "../../omnitruck"

module VagrantPlugins
  module Cinc
    module Cap
      module Windows
        module CincInstall
          # @param options [Hash] :project, :channel, :version, :url
          #   (:download_path is not supported by install.ps1 and is ignored)
          def self.cinc_install(machine, options)
            options = options.slice(:project, :channel, :version, :url)
            machine.communicate.sudo(Omnitruck.ps_command(**options))
          end
        end
      end
    end
  end
end
