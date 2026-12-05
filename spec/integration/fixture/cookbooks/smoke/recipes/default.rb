# Writes what the integration specs check: which client converged the node,
# and a value passed in through the provisioner's json option.
file "/tmp/cinc-smoke" do
  content <<~TEXT
    product=#{ChefUtils::Dist::Infra::PRODUCT}
    version=#{node["chef_packages"]["chef"]["version"]}
    message=#{node["smoke"]["message"]}
  TEXT
end
