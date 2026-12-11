require "vagrant"

module VagrantPlugins
  module Cinc
    # Loads the chef provisioner classes that ship inside Vagrant.
    #
    # The cinc provisioners subclass them, so every option that chef_zero and
    # chef_client accept (cookbooks_path, run_list, json, attempts, ...) works
    # the same way here. Only the parts that hard-code Chef (install, detect,
    # binary names and default paths) are replaced.
    module Upstream
      ROOT = Vagrant.source_root.join("plugins", "provisioners", "chef")

      def self.load(relative_path)
        path = ROOT.join("#{relative_path}.rb")
        if !path.file?
          raise LoadError, "vagrant-cinc could not find Vagrant's chef " \
            "provisioner at #{path}. This Vagrant version is not supported."
        end
        # Use the real path so this require and Vagrant's own require_relative
        # calls resolve to the same feature and the file loads only once.
        require path.realpath.to_s
      end
    end
  end
end
