require_relative "../upstream"
require_relative "cinc_behavior"

VagrantPlugins::Cinc::Upstream.load("provisioner/chef_client")

module VagrantPlugins
  module Cinc
    module Provisioner
      # Provisions with cinc-client against a Chef-compatible server. Takes
      # the same options as the chef_client provisioner.
      class CincClient < VagrantPlugins::Chef::Provisioner::ChefClient
        include CincBehavior

        def initialize(machine, config)
          super
          @logger = Log4r::Logger.new("vagrant::provisioners::cinc_client")
        end

        # Called by ChefClient#provision.
        def run_chef_client
          run_cinc_client
        end

        def guest_client_key_path
          config.client_key_path || Paths.client_key_path(windows: windows?)
        end
      end
    end
  end
end
