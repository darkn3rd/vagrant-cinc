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

  def fixture
    self.class.metadata.fetch(:fixture, FIXTURE)
  end

  def log_path
    fixture == FIXTURE ? LOG : LOG.sub(/\.log$/, "-client.log")
  end

  def vagrant(*args, env: {})
    full_env = CLEAN_ENV.merge(
      "VAGRANT_CWD"              => fixture,
      "VAGRANT_DEFAULT_PROVIDER" => PROVIDER,
      "VAGRANT_DOTFILE_PATH"     => File.join(ROOT, "tmp", "integration", File.basename(fixture), ".vagrant"),
      "BOX"                      => BOX,
    ).merge(env)

    # Run from the fixture directory: the chef configs expand relative
    # cookbooks_path and nodes_path against the current directory.
    output = +""
    status = nil
    FileUtils.mkdir_p(File.dirname(log_path))
    File.open(log_path, "a") do |file|
      file.sync = true
      file.puts "==> vagrant #{args.join(" ")}"
      Open3.popen2e(full_env, "vagrant", *args, chdir: fixture) do |input, stream, process|
        input.close
        stream.each_line do |line|
          file.write(line)
          output << line
        end
        status = process.value
      end
    end
    Result.new(output, status)
  end

  # Runs a command on the guest and returns its output.
  def ssh(command)
    vagrant("ssh", "-c", command)
  end

  def destroy
    result = vagrant("destroy", "-f")
    Dir.glob(File.join(fixture, "nodes", "*.json")).each { |f| File.delete(f) }
    result
  end
end

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.include VagrantRunner

  # One VM serves all the local-mode checks, so the examples must run in file order.
  config.order = :defined

  config.before(:context, :integration) do
    FileUtils.rm_f(log_path)
    puts "Integration: #{VagrantRunner::BOX} on #{VagrantRunner::PROVIDER} (log: #{log_path})"
    result = destroy
    raise "Could not reset test VM: #{result.output}" unless result.success?
  end

  config.after(:context, :integration) do
    unless ENV["KEEP_VM"]
      result = destroy
      raise "Could not clean up test VM: #{result.output}" unless result.success?
    end
  end
end
