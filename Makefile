NAME := vagrant-cinc
VERSION := $(shell sed -n 's/.*VERSION = "\(.*\)".*/\1/p' lib/vagrant-cinc/version.rb)
TAG := v$(VERSION)
GEM := pkg/$(NAME)-$(VERSION).gem
SOURCES := $(NAME).gemspec README.md CHANGELOG.md LICENSE $(shell find lib locales -type f)

.PHONY: version test integration build install uninstall clean \
	check-release publish tag github-release release

build: $(GEM)

$(GEM): $(SOURCES)
	mkdir -p pkg
	gem build $(NAME).gemspec --output $@

version:
	@echo $(VERSION)

test:
	script/test spec/unit

# Boots a VM. BOX, PROVIDER and KEEP_VM select and keep it; see
# spec/integration/integration_helper.rb.
integration:
	script/test spec/integration

install: $(GEM)
	vagrant plugin install $(GEM)

uninstall:
	vagrant plugin uninstall $(NAME)

clean:
	rm -rf pkg

# A release must come from a clean, pushed tree, and its version must
# not be on RubyGems or tagged yet: a pushed gem version can't be
# replaced, only yanked.
check-release:
	@test -n "$(VERSION)" || { echo "no VERSION in lib/vagrant-cinc/version.rb"; exit 1; }
	@test -z "$$(git status --porcelain)" || { echo "uncommitted or untracked files; commit them first"; exit 1; }
	@git fetch --quiet origin
	@test -z "$$(git log --oneline @{upstream}..HEAD 2>/dev/null)" || \
		{ echo "unpushed commits; push them first"; exit 1; }
	@! git rev-parse --quiet --verify "refs/tags/$(TAG)" >/dev/null || \
		{ echo "tag $(TAG) already exists; bump the version"; exit 1; }
	@code=$$(curl -s -o /dev/null -w '%{http_code}' \
		https://rubygems.org/api/v2/rubygems/$(NAME)/versions/$(VERSION).json); \
		test "$$code" = 404 || { echo "$(NAME) $(VERSION) is already on RubyGems; bump the version"; exit 1; }
	@echo "$(NAME) $(VERSION) can be released from $$(git branch --show-current) at $$(git rev-parse --short HEAD)"

# gem push asks for an MFA code from your authenticator app
publish: $(GEM)
	gem push $(GEM)

tag:
	git tag -a $(TAG) -m "$(NAME) $(VERSION)"
	git push origin $(TAG)

github-release: $(GEM)
	gh release create $(TAG) $(GEM) --title $(TAG) --generate-notes --verify-tag

release: check-release test
	$(MAKE) publish
	$(MAKE) tag
	$(MAKE) github-release
