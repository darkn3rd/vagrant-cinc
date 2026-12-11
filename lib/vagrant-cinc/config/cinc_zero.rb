require_relative "../upstream"
require_relative "cinc_defaults"

VagrantPlugins::Cinc::Upstream.load("config/chef_zero")

module VagrantPlugins
  module Cinc
    module Config
      class CincZero < VagrantPlugins::Chef::Config::ChefZero
        include CincDefaults

        def validate(machine)
          cinc_validate(super, "cinc zero provisioner")
        end
      end
    end
  end
end
