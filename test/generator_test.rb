# frozen_string_literal: true

# Checks the CLI's own behaviour with stand-in `rails` and `flutter` commands.
require "fileutils"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"

class GeneratorTest < Minitest::Test
  CLI = File.expand_path("../generator/bin/saasdevbox", __dir__)

  def setup
    @root = Dir.mktmpdir("saasdevbox test ") # The spaces are intentional.
    @tools = File.join(@root, "tools")
    @parent = File.join(@root, "my projects")
    FileUtils.mkdir_p([@tools, @parent])
  end

  def teardown
    FileUtils.rm_rf(@root)
  end

  def stub_tool(name, body)
    path = File.join(@tools, name)
    File.write(path, "#!/bin/sh\n#{body}\n")
    File.chmod(0o755, path)
  end

  def stub_tools
    %w[rails flutter git].each { |tool| stub_tool(tool, "exit 0") }
    stub_database
  end

  # Tools that leave behind what the generator expects from the real ones.
  def stub_working_tools
    stub_tools
    stub_tool("rails", <<~SH)
      echo "rails output"
      /bin/mkdir -p api/bin
      printf '#!/bin/sh\\nexit 0\\n' > api/bin/rails
      /bin/chmod +x api/bin/rails
      echo placeholder > api/README.md
    SH
    stub_tool("flutter", "[ \"$1\" = create ] && /bin/mkdir -p app/test && echo placeholder > app/README.md\nexit 0")
    stub_tool("bundle", "exit 0")
    stub_tool("git", "/bin/mkdir .git")
  end

  # Keeps each database as a directory, so that creating one is atomic, as in a
  # server. Records its calls. +broken+ names a database that cannot be created.
  def stub_database(broken: "none")
    FileUtils.mkdir_p(databases)
    stub_tool("saasdevbox-db", <<~SH)
      echo "$@" >> '#{database_log}'
      case $1 in
        create) [ "$3" = '#{broken}' ] && exit 1; /bin/mkdir '#{databases}'/"$3" ;;
        exists) [ -d '#{databases}'/"$3" ] ;;
        drop) /bin/rm -rf '#{databases}'/"$3" ;;
      esac
    SH
  end

  def databases
    File.join(@root, "databases")
  end

  def database_log
    File.join(@root, "database.log")
  end

  def drops
    File.readlines(database_log, chomp: true).grep(/\Adrop /).map { |line| line.split.last }
  end

  def cli(*arguments, path: @tools)
    Open3.capture2e({ "PATH" => path, "TMPDIR" => @root }, RbConfig.ruby, CLI, *arguments)
  end

  def test_rejects_invalid_and_reserved_names
    ["", "Shop", "1shop", "my-shop", "my shop", "../shop", "a;rm", "shop\n", "test", "class", "note", "string",
     "a" * 51].each do |name|
      output, status = cli("new", name, "--dir", @parent)
      refute status.success?, name.inspect
      assert_includes output, "invalid name", name.inspect
    end
    assert_empty Dir.children(@parent)
  end

  def test_reports_missing_tools
    output, status = cli("new", "shop", "--dir", @parent)

    refute status.success?
    assert_includes output, "missing tools: rails, flutter, git, saasdevbox-db"
    assert_empty Dir.children(@parent)
  end

  def test_rejects_an_unknown_database
    stub_tools
    output, status = cli("new", "shop", "--dir", @parent, "--database", "sqlite3")

    refute status.success?
    assert_includes output, "unknown database"
    assert_empty Dir.children(@parent)
  end

  def test_refuses_an_existing_database_and_drops_only_what_it_created
    stub_tools
    Dir.mkdir(File.join(databases, "shop_test"))

    output, status = cli("new", "shop", "--dir", @parent)

    refute status.success?
    assert_includes output, "database already exists: shop_test"
    assert_equal ["shop_development"], drops
    assert_equal ["shop_test"], Dir.children(databases)
    assert_empty Dir.children(@parent)
  end

  def test_stops_when_it_cannot_create_a_database
    stub_tools
    stub_database(broken: "shop_e2e")

    output, status = cli("new", "shop", "--dir", @parent)

    refute status.success?
    assert_includes output, "could not create database shop_e2e"
    assert_equal %w[shop_development shop_test], drops
    assert_empty Dir.children(@parent)
  end

  def test_concurrent_runs_with_the_same_name_do_not_share_databases
    stub_working_tools
    parents = Array.new(2) { |i| File.join(@root, "parent #{i}").tap { |dir| Dir.mkdir(dir) } }

    10.times do
      results = parents.map { |dir| Thread.new { cli("new", "shop", "--dir", dir) } }.map(&:value)

      winners = results.count { |_, status| status.success? }
      assert_operator winners, :<=, 1, results.map(&:first).join
      # A loser may have claimed nothing, but never removes the winner's data.
      expected = winners == 1 ? %w[shop_development shop_e2e shop_test] : []
      assert_equal expected, Dir.children(databases).sort
      assert_equal winners, parents.sum { |dir| Dir.children(dir).size }

      parents.each { |dir| FileUtils.rm_rf(File.join(dir, "shop")) }
      Dir.children(databases).each { |db| Dir.rmdir(File.join(databases, db)) }
    end
  end

  def test_an_interrupt_removes_what_the_run_created
    stub_tools
    stub_tool("rails", "kill -INT $PPID")

    output, status = cli("new", "shop", "--dir", @parent)

    assert_equal 130, status.exitstatus, output
    assert_empty Dir.children(databases)
    assert_empty Dir.children(@parent)
  end

  def test_shows_steps_and_keeps_command_output_in_a_log
    stub_working_tools

    output, status = cli("new", "shop", "--dir", @parent)

    assert status.success?, output
    assert_equal 5, output.scan(/^==> /).size
    refute_includes output, "rails output"
    assert_includes output, "cd #{File.join(@parent, 'shop').gsub(' ', '\\ ')}\n"
    assert_includes output, "script/dev"
    assert_includes File.read(output[/^Full log: (.+)$/, 1]), "rails output"
    project = File.join(@parent, "shop")
    assert File.directory?(File.join(project, ".git"))
    assert File.executable?(File.join(project, "script", "dev"))
    refute File.exist?(File.join(project, "api", "README.md"))
    refute File.exist?(File.join(project, "app", "README.md"))
    assert File.file?(File.join(project, "README.md"))
  end

  def test_verbose_shows_command_output
    stub_working_tools

    output, status = cli("new", "shop", "--dir", @parent, "--verbose")

    assert status.success?, output
    assert_includes output, "rails output"
  end

  def test_prints_the_log_when_a_command_fails
    stub_tools
    stub_tool("rails", "echo 'the cause' >&2\nexit 1")

    output, status = cli("new", "shop", "--dir", @parent)

    refute status.success?
    assert_includes output, "the cause"
    assert_includes File.read(output[/^Full log: (.+)$/, 1]), "the cause"
  end

  def test_explains_itself_without_failing_when_run_bare
    [[], ["--help"]].each do |arguments|
      output, status = cli(*arguments)

      assert status.success?, arguments.inspect
      assert_includes output, "Examples:"
      assert_includes output, "NAME: a-z"
      assert_includes output, "--verbose"
    end
  end

  def test_leaves_an_existing_destination_alone
    stub_tools
    FileUtils.mkdir_p(File.join(@parent, "shop"))
    File.write(File.join(@parent, "shop", "keep"), "mine")

    output, status = cli("new", "shop", "--dir", @parent)

    refute status.success?
    assert_includes output, "destination already exists"
    assert_equal "mine", File.read(File.join(@parent, "shop", "keep"))
  end

  def test_removes_only_its_own_directory_when_a_tool_fails
    stub_tools
    stub_tool("rails", "exit 1")
    File.write(File.join(@parent, "keep"), "mine")

    output, status = cli("new", "shop", "--dir", @parent)

    refute status.success?
    assert_includes output, "command failed: rails new"
    assert_equal %w[shop_development shop_test shop_e2e], drops
    assert_equal ["keep"], Dir.children(@parent)
  end

  def test_rejects_a_missing_parent_and_wrong_usage
    stub_tools

    output, status = cli("new", "shop", "--dir", File.join(@root, "absent"))
    refute status.success?
    assert_includes output, "parent directory does not exist"

    output, status = cli("make", "shop")
    refute status.success?
    assert_includes output, "Usage:"
  end

  def test_generated_ci_uses_the_box_flutter_release
    root = File.expand_path("..", __dir__)
    box = File.read(File.join(root, "box/Containerfile"))
    ci = File.read(File.join(root, "generator/templates/root/.github/workflows/ci.yml"))

    %w[FLUTTER_VERSION FLUTTER_SHA256].each do |key|
      assert_equal box[/^ARG #{key}=(\S+)/, 1], ci[/#{key}: (\S+)/, 1], key
    end
  end
end
