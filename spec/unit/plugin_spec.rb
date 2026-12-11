require "spec_helper"

RSpec.describe VagrantPlugins::Cinc::Plugin do
  let(:components) { described_class.components }

  it "registers the cinc_zero and cinc_client provisioners" do
    expect(components.configs[:provisioner].keys).to include(:cinc_zero, :cinc_client)
    expect(described_class.provisioner.to_hash.keys).to include(:cinc_zero, :cinc_client)
  end

  it "resolves the provisioner and config classes" do
    expect(described_class.provisioner[:cinc_zero]).to eq(VagrantPlugins::Cinc::Provisioner::CincZero)
    expect(described_class.provisioner[:cinc_client]).to eq(VagrantPlugins::Cinc::Provisioner::CincClient)
    expect(components.configs[:provisioner][:cinc_zero]).to eq(VagrantPlugins::Cinc::Config::CincZero)
  end

  it "registers install and detect capabilities for unix and windows guests" do
    [:linux, :freebsd, :darwin, :windows].each do |guest|
      expect(components.guest_capabilities[guest].keys).to include(:cinc_install, :cinc_installed)
    end
  end

  it "builds on Vagrant's own chef provisioners" do
    expect(VagrantPlugins::Cinc::Provisioner::CincZero.ancestors)
      .to include(VagrantPlugins::Chef::Provisioner::ChefZero)
    expect(VagrantPlugins::Cinc::Provisioner::CincClient.ancestors)
      .to include(VagrantPlugins::Chef::Provisioner::ChefClient)
  end
end
