require "shellwords"

require_relative "../version_match"

module VagrantPlugins
  module Cinc
    module Cap
      module Unix
        module CincInstalled
          # @param product [String] "cinc" or "cinc-workstation"
          # @param version [String, Symbol] a version, or :latest for any
          # @param bin_dir [String] directory that should hold cinc-client
          # @return [Boolean]
          def self.cinc_installed(machine, product, version, bin_dir)
            machine.communicate.test(command(version, bin_dir), sudo: true)
          end

          def self.command(version, bin_dir)
            client = File.join(bin_dir, Paths::CLIENT_BINARY).shellescape
            command = "test -x #{client}"
            if version != :latest
              pattern = VersionMatch.pattern(version).shellescape
              command << " && #{client} --version | grep -Eq #{pattern}"
            end
            command
          end
        end
      end
    end
  end
end
