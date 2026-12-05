require "spec_helper"

RSpec.describe VagrantPlugins::Cinc::Omnitruck do
  let(:base) { { project: "cinc", channel: "stable", url: "https://omnitruck.cinc.sh" } }

  it "builds the install.sh command for the latest version" do
    expect(described_class.sh_command(**base, version: :latest))
      .to eq("curl -fsSL https://omnitruck.cinc.sh/install.sh | sh -s -- -P cinc -c stable")
  end

  it "passes version and download path" do
    command = described_class.sh_command(**base, version: :"18.2.7",
      url: "https://omnitruck.cinc.sh/", download_path: "/tmp/dl")
    expect(command).to end_with("-P cinc -c stable -v 18.2.7 -d /tmp/dl")
    expect(command).to include("https://omnitruck.cinc.sh/install.sh")
  end

  it "builds the install.ps1 command" do
    expect(described_class.ps_command(**base, version: "18"))
      .to eq(". { iwr -useb 'https://omnitruck.cinc.sh/install.ps1' } | iex; " \
             "install -project 'cinc' -channel 'stable' -version '18'")
  end
end

RSpec.describe VagrantPlugins::Cinc::Cap::Unix::CincInstalled do
  it "checks for cinc-client in the bin dir" do
    expect(described_class.command(:latest, "/opt/cinc/bin"))
      .to eq("test -x /opt/cinc/bin/cinc-client")
  end

  it "also checks the version when one is pinned" do
    expect(described_class.command(:"18.2", "/opt/cinc/bin")).to eq(
      "test -x /opt/cinc/bin/cinc-client && /opt/cinc/bin/cinc-client --version" \
      " | grep -Eq \\(\\^\\|\\[\\^0-9.\\]\\)18\\[.\\]2\\(\\[\\^0-9\\]\\|\\$\\)"
    )
  end
end

RSpec.describe VagrantPlugins::Cinc::Cap::Windows::CincInstalled do
  it "matches the Cinc banner for the latest version" do
    expect(described_class.command(:latest, "C:/cinc-project/cinc/bin")).to eq(
      "if ((& 'C:/cinc-project/cinc/bin/cinc-client' --version) -Match 'Cinc') " \
      "{ exit 0 } else { exit 1 }"
    )
  end
end

RSpec.describe VagrantPlugins::Cinc::Cap::VersionMatch do
  let(:regex) { ->(v) { Regexp.new(described_class.pattern(v)) } }

  it "matches only the requested version" do
    expect("Cinc Client: 18.2.7").to match(regex["18.2"])
    expect("Cinc Client: 18.2.7").to match(regex["18.2.7"])
    expect("Cinc Client: 18.2.7").to match(regex["18"])
    expect("Cinc Client: 18.20.1").not_to match(regex["18.2"])
    expect("Cinc Client: 118.2.0").not_to match(regex["18.2"])
    expect("Cinc Client: 18.2.70").not_to match(regex["18.2.7"])
  end
end

RSpec.describe VagrantPlugins::Cinc::CommandBuilder do
  let(:config) do
    VagrantPlugins::Cinc::Config::CincZero.new.tap(&:finalize!)
  end

  def build(**opts)
    described_class.new(config, bin_dir: "/opt/cinc/bin",
      provisioning_path: "/tmp/vagrant-cinc", **opts).command
  end

  it "runs cinc-client in local mode" do
    expect(build(local_mode: true)).to eq(
      "/opt/cinc/bin/cinc-client --config /tmp/vagrant-cinc/client.rb " \
      "--json-attributes /tmp/vagrant-cinc/dna.json --local-mode " \
      "--log_level info --force-formatter"
    )
  end

  it "adds binary_env, --no-color and extra arguments" do
    config.binary_env = "FOO=1"
    config.arguments = " --why-run "
    expect(build(colored: false)).to eq(
      "FOO=1 /opt/cinc/bin/cinc-client --config /tmp/vagrant-cinc/client.rb " \
      "--json-attributes /tmp/vagrant-cinc/dna.json --log_level info " \
      "--no-color --force-formatter --why-run"
    )
  end

  it "uses Windows paths on Windows" do
    command = described_class.new(config, bin_dir: "C:/cinc-project/cinc/bin",
      provisioning_path: "/vagrant-cinc", windows: true).command
    expect(command).to start_with(
      "C:\\cinc-project\\cinc\\bin\\cinc-client --config C:\\vagrant-cinc\\client.rb"
    )
  end
end
