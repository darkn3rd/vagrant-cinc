require_relative "../version_match"

module VagrantPlugins
  module Cinc
    module Cap
      module Windows
        module CincInstalled
          # @return [Boolean]
          def self.cinc_installed(machine, product, version, bin_dir)
            machine.communicate.test(command(version, bin_dir), sudo: true)
          end

          def self.command(version, bin_dir)
            client  = File.join(bin_dir, Paths::CLIENT_BINARY).gsub("'", "''")
            pattern = version == :latest ? "Cinc" : VersionMatch.pattern(version)
            "if ((& '#{client}' --version) -Match '#{pattern}') " \
              "{ exit 0 } else { exit 1 }"
          end
        end
      end
    end
  end
end
