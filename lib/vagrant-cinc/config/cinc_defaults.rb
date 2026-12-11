require "vagrant"

require_relative "../paths"

module VagrantPlugins
  module Cinc
    module Config
      # Mixed into the cinc config classes to swap Chef's defaults for Cinc's.
      # Everything else (option names, merging, validation) comes from
      # Vagrant's chef config classes.
      module CincDefaults
        UNSET = Vagrant::Plugin::V2::Config::UNSET_VALUE
        DEFAULT_OMNIBUS_URL = "https://omnitruck.cinc.sh".freeze

        def finalize!
          @product     = Paths::DEFAULT_PRODUCT if @product == UNSET
          @omnibus_url = DEFAULT_OMNIBUS_URL    if @omnibus_url == UNSET
          super
        end

        private

        # Vagrant's chef configs report errors under "chef zero provisioner"
        # and the like. Report them under the cinc name instead, and add the
        # cinc-specific checks.
        def cinc_validate(upstream_result, section)
          errors = upstream_result.values.flatten

          if !Paths::PRODUCTS.include?(product.to_s)
            errors << I18n.t("vagrant_cinc.config.unknown_product",
              product: product, products: Paths::PRODUCTS.join(", "))
          end

          { section => errors }
        end
      end
    end
  end
end
