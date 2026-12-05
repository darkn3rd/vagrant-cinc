module VagrantPlugins
  module Cinc
    # Default guest locations for a Cinc install. Cinc rebrands Chef's paths:
    # /opt/chef becomes /opt/cinc, /etc/chef becomes /etc/cinc, /var/chef
    # becomes /var/cinc and C:\opscode becomes C:\cinc-project.
    module Paths
      DEFAULT_PRODUCT  = "cinc".freeze
      PRODUCTS         = %w[cinc cinc-workstation].freeze
      CLIENT_BINARY    = "cinc-client".freeze

      module_function

      # Directory holding cinc-client for the given product.
      def bin_dir(product, windows:)
        if windows
          "C:/cinc-project/#{product}/bin"
        else
          "/opt/#{product}/bin"
        end
      end

      def provisioning_path(windows:)
        windows ? "C:/vagrant-cinc" : "/tmp/vagrant-cinc"
      end

      def file_cache_path(windows:)
        windows ? "C:/cinc-project/cache" : "/var/cinc/cache"
      end

      def file_backup_path(windows:)
        windows ? "C:/cinc-project/backup" : "/var/cinc/backup"
      end

      def client_key_path(windows:)
        windows ? "C:/cinc-project/client.pem" : "/etc/cinc/client.pem"
      end
    end
  end
end
