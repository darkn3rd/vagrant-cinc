require "spec_helper"

RSpec.describe VagrantPlugins::Cinc::Provisioner::CincZero do
  let(:communicator) { double("communicate") }
  let(:guest)        { double("guest") }
  let(:ui)           { double("ui", info: nil, warn: nil, detail: nil) }
  let(:communicator_type) { :ssh }
  let(:vm_config) do
    double("vm", communicator: communicator_type, hostname: nil, boot_timeout: 1)
  end
  let(:machine) do
    double("machine",
      communicate: communicator,
      guest:       guest,
      ui:          ui,
      config:      double("root config", vm: vm_config),
      env:         double("env", ui: double("env ui", color?: true)))
  end
  let(:config) do
    VagrantPlugins::Cinc::Config::CincZero.new.tap do |c|
      c.node_name = "test"
      c.run_list = ["recipe[hello]"]
    end
  end

  subject(:provisioner) do
    config.finalize!
    described_class.new(machine, config)
  end

  describe "paths" do
    it "uses /opt/cinc/bin and cinc-client on unix guests" do
      expect(provisioner.cinc_bin_dir).to eq("/opt/cinc/bin")
      expect(provisioner.chef_binary_path("chef-client")).to eq("/opt/cinc/bin/cinc-client")
      expect(provisioner.guest_provisioning_path).to eq("/tmp/vagrant-cinc")
      expect(provisioner.guest_file_cache_path).to eq("/var/cinc/cache")
      expect(provisioner.guest_file_backup_path).to eq("/var/cinc/backup")
    end

    it "follows product and binary_path" do
      config.product = "cinc-workstation"
      expect(provisioner.cinc_bin_dir).to eq("/opt/cinc-workstation/bin")

      config.binary_path = "/usr/local/bin"
      expect(provisioner.chef_binary_path("chef-client")).to eq("/usr/local/bin/cinc-client")
    end

    context "on windows guests" do
      let(:communicator_type) { :winrm }

      it "uses the cinc-project directories" do
        expect(provisioner.cinc_bin_dir).to eq("C:/cinc-project/cinc/bin")
        expect(provisioner.guest_file_cache_path).to eq("C:/cinc-project/cache")
      end
    end
  end

  describe "#verify_binary" do
    it "tests that the binary is executable" do
      expect(communicator).to receive(:sudo).with("test -x /opt/cinc/bin/cinc-client",
        hash_including(error_class: VagrantPlugins::Cinc::CincError, error_key: :binary_not_found))
      provisioner.verify_binary("/opt/cinc/bin/cinc-client")
    end
  end

  describe "#install_chef" do
    before { allow(guest).to receive(:capability?).and_return(true) }

    it "does nothing when cinc is already installed" do
      expect(guest).to receive(:capability)
        .with(:cinc_installed, "cinc", :latest, "/opt/cinc/bin").and_return(true)
      expect(guest).not_to receive(:capability).with(:cinc_install, anything)
      provisioner.install_chef
    end

    it "installs from the cinc omnitruck when missing" do
      results = [false, true]
      allow(guest).to receive(:capability).with(:cinc_installed, any_args) { results.shift }
      expect(guest).to receive(:capability).with(:cinc_install,
        hash_including(project: "cinc", url: "https://omnitruck.cinc.sh", channel: "stable"))
      provisioner.install_chef
    end

    it "fails when cinc is still missing after install" do
      allow(guest).to receive(:capability).with(:cinc_installed, any_args).and_return(false)
      allow(guest).to receive(:capability).with(:cinc_install, anything)
      expect { provisioner.install_chef }
        .to raise_error(VagrantPlugins::Cinc::CincError, %r{/opt/cinc/bin})
    end

    it "skips everything when install is false" do
      config.install = false
      expect(guest).not_to receive(:capability)
      provisioner.install_chef
    end
  end

  describe "#run_chef_zero" do
    before { allow(guest).to receive(:capability?).with(:wait_for_reboot).and_return(false) }

    it "runs cinc-client in local mode" do
      expect(communicator).to receive(:sudo)
        .with(%r{\A/opt/cinc/bin/cinc-client .*--local-mode}, hash_including(elevated: true))
        .and_return(0)
      provisioner.run_chef_zero
    end

    it "runs again after a reboot request" do
      expect(communicator).to receive(:sudo).twice.and_return(259, 0)
      provisioner.run_chef_zero
    end

    it "raises when it never converges" do
      allow(communicator).to receive(:sudo).and_return(1)
      expect { provisioner.run_chef_zero }
        .to raise_error(VagrantPlugins::Cinc::CincError, /never completed/)
    end
  end
end

RSpec.describe VagrantPlugins::Cinc::Provisioner::CincClient do
  let(:machine) do
    double("machine",
      config: double("root config", vm: double("vm", communicator: :ssh, hostname: "web")),
      ui: double("ui", info: nil))
  end

  it "keeps the client key under /etc/cinc" do
    config = VagrantPlugins::Cinc::Config::CincClient.new.tap(&:finalize!)
    provisioner = described_class.new(machine, config)
    expect(provisioner.guest_client_key_path).to eq("/etc/cinc/client.pem")
    expect(provisioner.chef_binary_path("chef-client")).to eq("/opt/cinc/bin/cinc-client")
  end
end
