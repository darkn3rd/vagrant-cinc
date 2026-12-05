require "shellwords"

module VagrantPlugins
  module Cinc
    # Builds the commands that run Cinc's omnitruck installer
    # (https://omnitruck.cinc.sh), a mirror of Chef's install.sh/install.ps1.
    module Omnitruck
      module_function

      def sh_command(project:, channel:, version:, url:, download_path: nil)
        args = ["-P", project.to_s, "-c", channel.to_s]
        args += ["-v", version.to_s] if version != :latest
        args += ["-d", download_path.to_s] if download_path

        script = "#{url.to_s.chomp("/")}/install.sh"
        "curl -fsSL #{script.shellescape} | sh -s -- #{args.shelljoin}"
      end

      def ps_command(project:, channel:, version:, url:)
        script = "#{url.to_s.chomp("/")}/install.ps1"
        command = ". { iwr -useb #{ps_quote(script)} } | iex; install"
        command << " -project #{ps_quote(project)} -channel #{ps_quote(channel)}"
        command << " -version #{ps_quote(version)}" if version != :latest
        command
      end

      def ps_quote(value)
        "'#{value.to_s.gsub("'", "''")}'"
      end
    end
  end
end
