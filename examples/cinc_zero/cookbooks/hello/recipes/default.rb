file "/tmp/hello-from-cinc" do
  content "Converged by #{ChefUtils::Dist::Infra::PRODUCT} #{node["chef_packages"]["chef"]["version"]}\n"
end
