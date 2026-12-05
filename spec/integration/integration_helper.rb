require "fileutils"
require "open3"

# Drives the real `vagrant` command against spec/integration/fixture.
#
#   BOX       box to test (default hako/debian-13)
#   PROVIDER  provider to boot it with (default virtualbox)
#   KEEP_VM   set to keep the VM after the run, for debugging
#
# Each command's output is appended to tmp/integration/<box>.log.
module VagrantRunner
  ROOT    = File.expand_path("../..", __dir__)
  FIXTURE = File.join(__dir__, "fixture")
  BOX      = ENV.fetch("BOX", "hako/debian-13")
  PROVIDER = ENV.fetch("PROVIDER", "virtualbox")
  LOG      = File.join(ROOT, "tmp", "integration", "#{BOX.tr("/", "_")}.log")

  # script/test points these at Vagrant's embedded gems. Clear them so the
  # vagrant launcher sets up its own environment.
  CLEAN_ENV = %w[GEM_HOME GEM_PATH RUBYOPT RUBYLIB BUNDLE_GEMFILE].to_h { |k| [k, nil] }

  Result = Struct.new(:output, :status) do
    def success? = status.success?
  end

  module_function

  def vagrant(*args, env: {})
    full_env = CLEAN_ENV.merge(
      "VAGRANT_CWD"              => FIXTURE,
      "VAGRANT_DEFAULT_PROVIDER" => PROVIDER,
      "BOX"                      => BOX,
    ).merge(env)

    # Run from the fixture directory: the chef configs expand relative
    # cookbooks_path and nodes_path against the current directory.
    output, status = Open3.capture2e(full_env, "vagrant", *args, chdir: FIXTURE)
    log(args, env, output)
    Result.new(output, status)
  end

  # Runs a command on the guest and returns its output.
  def ssh(command)
    vagrant("ssh", "-c", command)
  end

  def destroy
    vagrant("destroy", "-f")
    Dir.glob(File.join(FIXTURE, "nodes", "*.json")).each { |f| File.delete(f) }
  end

  def log(args, env, output)
    FileUtils.mkdir_p(File.dirname(LOG))
    File.open(LOG, "a") do |f|
      settings = env.map { |k, v| "#{k}=#{v}" }.join(" ")
      f.puts "==> #{settings} vagrant #{args.join(" ")}".squeeze(" ")
      f.puts output
    end
  end
end

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.include VagrantRunner

  # One VM serves the whole run, so the examples must run in file order.
  config.order = :defined

  config.before(:suite) do
    FileUtils.rm_f(VagrantRunner::LOG)
    puts "Integration: #{VagrantRunner::BOX} on #{VagrantRunner::PROVIDER} " \
      "(log: #{VagrantRunner::LOG.delete_prefix("#{VagrantRunner::ROOT}/")})"
    VagrantRunner.destroy
  end

  config.after(:suite) do
    VagrantRunner.destroy unless ENV["KEEP_VM"]
  end
end
