require_relative "lib/vagrant-cinc/version"

Gem::Specification.new do |spec|
  spec.name          = "vagrant-cinc"
  spec.version       = VagrantPlugins::Cinc::VERSION
  spec.authors       = ["Joaquin Menchaca"]
  spec.license       = "MIT"

  spec.summary       = "Cinc provisioners (cinc_zero, cinc_client) for Vagrant."
  spec.description   = <<~DESC
    Adds cinc_zero and cinc_client provisioners to Vagrant. They accept the
    same options as Vagrant's built-in chef_zero and chef_client provisioners,
    but install, detect and run Cinc Client (the free distribution of Chef
    Infra Client) instead of Chef.
  DESC
  spec.homepage      = "https://github.com/darkn3rd/vagrant-cinc"
  spec.metadata      = {
    "source_code_uri" => spec.homepage,
    "bug_tracker_uri" => "#{spec.homepage}/issues",
    "changelog_uri"   => "#{spec.homepage}/blob/main/CHANGELOG.md"
  }

  spec.required_ruby_version = ">= 3.0"

  spec.files = Dir["lib/**/*.rb", "locales/*.yml", "LICENSE", "README.md", "CHANGELOG.md"]
  spec.require_paths = ["lib"]
end
