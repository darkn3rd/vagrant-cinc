require "spec_helper"
require "tmpdir"

RSpec.describe "cinc provisioner config" do
  let(:root) { Dir.mktmpdir }
  let(:machine) { double("machine", env: double("env", root_path: root)) }

  after { FileUtils.rm_rf(root) }

  shared_examples "cinc defaults" do
    it "defaults product and omnibus_url to Cinc's" do
      subject.finalize!
      expect(subject.product).to eq("cinc")
      expect(subject.omnibus_url).to eq("https://omnitruck.cinc.sh")
    end

    it "keeps values set in the Vagrantfile" do
      subject.product = "cinc-workstation"
      subject.omnibus_url = "https://mirror.example.com"
      subject.finalize!
      expect(subject.product).to eq("cinc-workstation")
      expect(subject.omnibus_url).to eq("https://mirror.example.com")
    end

    it "keeps the chef defaults for everything else" do
      subject.finalize!
      expect(subject.channel).to eq("stable")
      expect(subject.version).to eq(:latest)
      expect(subject.install).to eq(true)
      expect(subject.log_level).to eq(:info)
      expect(subject.attempts).to eq(1)
    end

    it "accepts the chef recipe and role helpers" do
      subject.add_recipe("hello")
      subject.add_role("web")
      expect(subject.run_list).to eq(["recipe[hello]", "role[web]"])
    end
  end

  describe VagrantPlugins::Cinc::Config::CincZero do
    subject { described_class.new }

    include_examples "cinc defaults"

    def valid!
      Dir.mkdir(File.join(root, "nodes"))
      subject.cookbooks_path = File.join(root, "cookbooks")
      subject.nodes_path = File.join(root, "nodes")
    end

    it "reports errors under the cinc zero section" do
      valid!
      subject.finalize!
      expect(subject.validate(machine)).to eq("cinc zero provisioner" => [])
    end

    it "keeps chef_zero's validation" do
      subject.finalize!
      errors = subject.validate(machine)["cinc zero provisioner"]
      expect(errors.join).to match(/nodes_path/)
    end

    it "rejects products that are not Cinc" do
      valid!
      subject.product = "chef"
      subject.finalize!
      errors = subject.validate(machine)["cinc zero provisioner"]
      expect(errors.join).to include('`product` is "chef"')
    end
  end

  describe VagrantPlugins::Cinc::Config::CincClient do
    subject { described_class.new }

    include_examples "cinc defaults"

    it "reports errors under the cinc client section" do
      subject.chef_server_url = "https://cinc.example.com"
      subject.validation_key_path = "validation.pem"
      subject.finalize!
      expect(subject.validate(machine)).to eq("cinc client provisioner" => [])
    end

    it "keeps chef_client's validation" do
      subject.finalize!
      errors = subject.validate(machine)["cinc client provisioner"]
      expect(errors.size).to eq(2)
    end
  end
end
