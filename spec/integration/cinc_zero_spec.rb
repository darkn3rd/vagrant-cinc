require_relative "integration_helper"

# End-to-end checks of the cinc_zero provisioner on a real VM. The examples
# share one VM and build on each other, so they run in order.
RSpec.describe "cinc_zero provisioner", :integration do
  def smoke_file
    result = ssh("cat /tmp/cinc-smoke")
    expect(result).to be_success, result.output
    result.output
  end

  def installed_version
    output = ssh("/opt/cinc/bin/cinc-client --version").output
    output[/Cinc Client: (\d+\.\d+\.\d+)/, 1] || raise("no version in: #{output}")
  end

  it "installs Cinc and converges on the first up" do
    result = vagrant("up", "--provider", VagrantRunner::PROVIDER)

    expect(result).to be_success, result.output
    expect(result.output).to include("Installing Cinc (cinc, version latest)")
    expect(result.output).to include("Running cinc-client (local mode)")
    expect(result.output).not_to match(/could not detect chef/i)
  end

  it "runs the recipe with cinc-client and the provisioner's json" do
    expect(smoke_file).to include("product=Cinc Client")
    expect(smoke_file).to include("message=hello from vagrant-cinc")
  end

  it "detects the existing install when provisioning again" do
    result = vagrant("provision")

    expect(result).to be_success, result.output
    expect(result.output).to include("Cinc (cinc, version latest) is already installed")
    expect(result.output).not_to include("Installing Cinc")
  end

  it "accepts the installed version when it is pinned" do
    pinned = installed_version.split(".").first(2).join(".")
    result = vagrant("provision", env: { "CINC_VERSION" => pinned })

    expect(result).to be_success, result.output
    expect(result.output).to include("Cinc (cinc, version #{pinned}) is already installed")
  end

  it "skips install and detection when install is false" do
    result = vagrant("provision", env: { "CINC_INSTALL" => "false" })

    expect(result).to be_success, result.output
    expect(result.output).not_to include("already installed")
    expect(result.output).not_to include("Installing Cinc")
    expect(result.output).to include("Running cinc-client (local mode)")
  end
end
