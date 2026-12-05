require_relative "../paths"

module VagrantPlugins
  module Cinc
    module Cap
      module VersionMatch
        # A regular expression (valid in both POSIX ERE and .NET) that matches
        # `cinc-client --version` output for the requested version. "18.2"
        # matches "Cinc Client: 18.2.7" but not "18.20.1" or "118.2".
        def self.pattern(version)
          escaped = version.to_s.gsub(".", "[.]")
          "(^|[^0-9.])#{escaped}([^0-9]|$)"
        end
      end
    end
  end
end
