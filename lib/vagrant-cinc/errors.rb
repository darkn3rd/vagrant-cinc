require "vagrant"

module VagrantPlugins
  module Cinc
    class CincError < Vagrant::Errors::VagrantError
      error_namespace("vagrant_cinc.errors")
    end
  end
end
