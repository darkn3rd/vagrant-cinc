require_relative "../upstream"
require_relative "cinc_behavior"

VagrantPlugins::Cinc::Upstream.load("provisioner/chef_zero")

module VagrantPlugins
  module Cinc
    module Provisioner
      # Provisions with cinc-client in local mode (chef-zero). Takes the same
      # options as the chef_zero provisioner.
      class CincZero < VagrantPlugins::Chef::Provisioner::ChefZero
        include CincBehavior

        def initialize(machine, config)
          super
          @logger = Log4r::Logger.new("vagrant::provisioners::cinc_zero")
        end

        # Called by ChefZero#provision.
        def run_chef_zero
          run_cinc_client(local_mode: true)
        end
      end
    end
  end
end
