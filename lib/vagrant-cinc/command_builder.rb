require_relative "paths"

module VagrantPlugins
  module Cinc
    # Builds the cinc-client command line run on the guest.
    class CommandBuilder
      # @param config [Config::CincZero, Config::CincClient]
      # @param bin_dir [String] directory holding cinc-client
      # @param provisioning_path [String] guest directory holding client.rb
      #   and dna.json
      def initialize(config, bin_dir:, provisioning_path:, windows: false,
                     colored: true, local_mode: false)
        @config            = config
        @bin_dir           = bin_dir
        @provisioning_path = provisioning_path
        @windows           = windows
        @colored           = colored
        @local_mode        = local_mode
      end

      def command
        [@config.binary_env, binary, *args].compact.join(" ")
      end

      def binary
        guest_path(File.join(@bin_dir, Paths::CLIENT_BINARY))
      end

      def args
        args = [
          "--config", guest_path(File.join(@provisioning_path, "client.rb")),
          "--json-attributes", guest_path(File.join(@provisioning_path, "dna.json")),
        ]
        args << "--local-mode" if @local_mode
        args += ["--log_level", @config.log_level.to_s] if @config.log_level
        args << "--no-color" if !@colored
        args << "--force-formatter" if @config.install
        args << @config.arguments.strip if @config.arguments
        args
      end

      private

      def guest_path(path)
        return path if !@windows

        path = path.tr("/", "\\")
        path = "C:#{path}" if path.start_with?("\\")
        path
      end
    end
  end
end
