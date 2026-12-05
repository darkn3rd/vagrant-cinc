require "vagrant"
require "vagrant-cinc"

VagrantPlugins::Cinc::Plugin.setup_i18n

require "vagrant-cinc/config/cinc_zero"
require "vagrant-cinc/config/cinc_client"
require "vagrant-cinc/provisioner/cinc_zero"
require "vagrant-cinc/provisioner/cinc_client"
require "vagrant-cinc/cap/unix/cinc_installed"
require "vagrant-cinc/cap/unix/cinc_install"
require "vagrant-cinc/cap/windows/cinc_installed"
require "vagrant-cinc/cap/windows/cinc_install"

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.order = :random
end
