source "https://rubygems.org"

# Vagrant is not published to rubygems; plugins develop against the source.
# Vagrant 2.4.x needs Ruby < 3.4. script/test avoids all of this by using the
# Ruby and gems inside an installed Vagrant.
group :development do
  gem "vagrant", git: "https://github.com/hashicorp/vagrant.git", tag: "v2.4.9"
  gem "rake"
  gem "rspec", "~> 3.13"
end

group :plugins do
  gemspec
end
