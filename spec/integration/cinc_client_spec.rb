require "json"
require_relative "integration_helper"

RSpec.describe "cinc_client provisioner", :integration,
  fixture: File.join(VagrantRunner::ROOT, "examples/cinc_client") do
  it "converges in server mode and saves the node on the remote Chef API" do
    %w[server client].each do |machine|
      result = vagrant("up", machine, "--provider", VagrantRunner::PROVIDER)
      expect(result).to be_success, result.output
      expect(result.output).to include("Running cinc-client (server mode)") if machine == "client"
    end

    result = vagrant("ssh", "server", "-c", "curl -fsS http://192.168.56.71:8889/nodes/cinc-smoke")
    expect(result).to be_success, result.output
    expect(JSON.parse(result.output).dig("normal", "smoke", "message")).to eq("hello from server mode")
  end
end
