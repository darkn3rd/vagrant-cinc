require_relative "../upstream"
require_relative "cinc_defaults"

VagrantPlugins::Cinc::Upstream.load("config/chef_client")

module VagrantPlugins
  module Cinc
    module Config
      class CincClient < VagrantPlugins::Chef::Config::ChefClient
        include CincDefaults

        def validate(machine)
          cinc_validate(super, "cinc client provisioner")
        end
      end
    end
  end
end
