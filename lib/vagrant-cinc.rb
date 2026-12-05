begin
  require "vagrant"
rescue LoadError
  raise "The vagrant-cinc plugin must be run within Vagrant."
end

require_relative "vagrant-cinc/version"
require_relative "vagrant-cinc/plugin"
