# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"
require_relative "context"
require_relative "classify"
require_relative "baseline"

# `vibedevbox init`: adds the engineering method (constitution, skills, subagents,
# agent rules and a loop configuration) to an existing repository, around its own
# architecture, tools and conventions. It never replaces a file: what exists is
# kept, and a section is appended to an existing AGENTS.md or CLAUDE.md only with
# the developer's consent. Everything it would do is shown before it does it.
module Vibedevbox::Init
  TEMPLATES = File.expand_path("../templates", __dir__)
  CONFIG = ".vibedevbox.yml"
  MARK = "<!-- vibedevbox:begin"
  # The marker and configuration file before the rename to VibeDevBox (decision 0024).
  LEGACY_MARK = "<!-- saasdevbox:begin"
  LEGACY_CONFIG = ".saasdevbox.yml"
  # Constitution files that hold for any project, taken as they are from the generator.
  GENERIC = %w[PRINCIPLES SKILL_ROUTING PARANOID_ROUTING IMPLEMENTATION COMPLETION LOOP RESEARCH].freeze
  LIBRARY = %w[README.md sources.md evidence/README.md research/README.md experiments/README.md objectives/README.md].freeze
  STACK_SKILLS = %w[rails-api flutter-app go-web phoenix].freeze
  PRIVACY_SKILLS = %w[personal-data data-lifecycle privacy-assessment children-data privacy-incident].freeze
  # Always protected from the loop's agents: the rules they follow and how they are checked.
  ALWAYS_PROTECTED = [CONFIG, "AGENTS.md", "CLAUDE.md", ".constitution/**", ".agents/**", ".claude/**", ".codex/**",
                      ".knowledge-library/evidence/**"].freeze

  KINDS = {
    "saas" => "SaaS application", "commercial" => "Commercial software", "open_source" => "Open-source project",
    "desktop" => "Desktop or native application", "systems" => "Systems programming", "library" => "Library or SDK",
    "personal" => "Personal or experimental software", "other" => "Other"
  }.freeze
  CONFIDENTIALITY = {
    "public" => "Public: the code is open source",
    "proprietary" => "Proprietary: the code belongs to a company and must not leave approved services",
    "restricted" => "Restricted: regulated or confidential code; only explicitly approved services, nothing stored outside"
  }.freeze
  AGENTS = { "claude" => "Claude Code (Anthropic)", "codex" => "Codex (OpenAI)" }.freeze
  AUTH = {
    "host" => "Your login on the host (personal account)", "box" => "A login made in the box for this work",
    "key" => "An API key from the environment"
  }.freeze

  class Invalid < StandardError; end

  module_function

  # --- What the repository already has ---------------------------------------

  def read(root, path)
    full = File.join(root, path)
    File.file?(full) && !File.symlink?(full) ? File.read(full, encoding: "UTF-8", invalid: :replace) : nil
  end

  def exists?(root, path) = File.exist?(File.join(root, path)) || File.symlink?(File.join(root, path))

  # Technologies, suggested checks and the files that define dependencies or
  # checks. Suggestions only: the developer confirms or replaces them.
  def detect(root)
    found = { technologies: [], checks: [], protected: [], skills: [] }
    add = lambda do |tech, checks: [], protected: [], skill: nil|
      found[:technologies] << tech
      found[:checks].concat(checks)
      found[:protected].concat(protected.select { |path| path.include?("*") || exists?(root, path) })
      found[:skills] << skill if skill
    end
    if exists?(root, "Cargo.toml")
      add.call("Rust (Cargo)", checks: ["cargo fmt --check", "cargo clippy --all-targets -- -D warnings", "cargo test"],
                               protected: %w[Cargo.toml Cargo.lock])
    end
    if (go = read(root, "go.mod"))
      add.call("Go", checks: ['test -z "$(gofmt -l .)"', "go vet ./...", "go test ./..."], protected: %w[go.mod go.sum],
                     skill: go.include?("github.com/a-h/templ") ? "go-web" : nil)
    end
    if (package = read(root, "package.json"))
      scripts = (JSON.parse(package)["scripts"] rescue nil) || {}
      manager = if exists?(root, "pnpm-lock.yaml") then "pnpm"
                elsif exists?(root, "yarn.lock") then "yarn"
                else "npm"
                end
      checks = %w[lint typecheck test].select { |name| scripts.is_a?(Hash) && scripts.key?(name) }
                                      .map { |name| name == "test" && manager == "npm" ? "npm test" : "#{manager} run #{name}" }
      add.call("JavaScript or TypeScript (#{manager})", checks: checks,
               protected: %w[package.json package-lock.json pnpm-lock.yaml yarn.lock])
    end
    if %w[pyproject.toml setup.py setup.cfg requirements.txt].any? { |path| exists?(root, path) }
      add.call("Python", checks: exists?(root, "tests") || exists?(root, "test") ? ["python -m pytest"] : [],
                         protected: %w[pyproject.toml setup.py setup.cfg requirements.txt requirements-dev.txt poetry.lock uv.lock Pipfile Pipfile.lock])
    end
    if (gemfile = read(root, "Gemfile"))
      checks = []
      checks << "bundle exec rspec" if exists?(root, "spec")
      checks << "bundle exec rake test" if exists?(root, "test") && checks.empty?
      add.call("Ruby (Bundler)", checks: checks, protected: %w[Gemfile Gemfile.lock *.gemspec],
                                 skill: gemfile.match?(/^\s*gem ["']rails["']/) ? "rails-api" : nil)
    end
    if (pubspec = read(root, "pubspec.yaml"))
      flutter = pubspec.match?(/^\s+flutter:\s*$|sdk: flutter/)
      tool = flutter ? "flutter" : "dart"
      add.call(flutter ? "Flutter" : "Dart", checks: ["#{tool} analyze", "#{tool} test"],
                                             protected: %w[pubspec.yaml pubspec.lock analysis_options.yaml],
                                             skill: flutter ? "flutter-app" : nil)
    end
    if (mix = read(root, "mix.exs"))
      add.call("Elixir (Mix)", checks: ["mix format --check-formatted", "mix test"], protected: %w[mix.exs mix.lock],
                               skill: mix.include?(":phoenix") ? "phoenix" : nil)
    end
    if exists?(root, "CMakeLists.txt")
      add.call("C or C++ (CMake)", checks: ["cmake -S . -B build", "cmake --build build", "ctest --test-dir build --output-on-failure"],
                                   protected: %w[CMakeLists.txt])
    end
    add.call("Meson", checks: ["meson setup build", "meson test -C build"], protected: %w[meson.build]) if exists?(root, "meson.build")
    if (make = read(root, "Makefile"))
      target = %w[check test].find { |name| make.match?(/^#{name}:/) }
      add.call("Make", checks: target ? ["make #{target}"] : [], protected: %w[Makefile])
    end
    found[:protected] << ".github/workflows/**" if exists?(root, ".github/workflows")
    found[:protected] << ".gitlab-ci.yml" if exists?(root, ".gitlab-ci.yml")
    found.transform_values(&:uniq)
  end

  # The project's own documents and agent instructions, which stay authoritative.
  def documents(root)
    candidates = %w[README.md README.rst README CONTRIBUTING.md ARCHITECTURE.md SECURITY.md CHANGELOG.md docs doc
                    AGENTS.md CLAUDE.md GEMINI.md .cursorrules .github/copilot-instructions.md]
    candidates.select { |path| exists?(root, path) }
  end

  def decisions_place(root)
    found = %w[docs/decisions docs/adr doc/adr doc/decisions adr decisions].find { |path| File.directory?(File.join(root, path)) }
    found ? "`#{found}/` (the project's own)" : "`docs/decisions/`, one file per decision (create it with the first one)"
  end

  # --- Answers ------------------------------------------------------------------

  # An existing configuration wins over what detection suggests: files it recovers
  # must agree with what the developer already approved.
  def defaults(root, detected)
    base = {
      "project" => File.basename(root), "description" => "", "kind" => "other", "architecture" => "",
      "checks" => detected[:checks], "protected" => detected[:protected], "confidentiality" => "proprietary",
      "agents" => [], "auth" => %w[box key], "memory" => false, "check_hosts" => [], "constraints" => "",
      "personal_data" => false, "modify_existing" => false
    }
    base.merge(existing_config(root).slice(*%w[project checks protected agents auth memory check_hosts]))
  end

  def existing_config(root)
    text = read(root, CONFIG) || read(root, LEGACY_CONFIG)
    data = text && (YAML.safe_load(text) rescue nil)
    data.is_a?(Hash) ? data : {}
  end

  LIST_KEYS = %w[checks protected agents auth check_hosts].freeze

  # Fills in the defaults for what the answers leave out, and refuses anything else.
  def validate(answers, defaults, source)
    unknown = answers.keys - defaults.keys
    raise Invalid, "#{source}: unknown answers #{unknown.join(', ')}; known: #{defaults.keys.join(', ')}" unless unknown.empty?

    result = defaults.merge(answers)
    { "kind" => KINDS, "confidentiality" => CONFIDENTIALITY }.each do |key, allowed|
      raise Invalid, "#{source}: #{key} must be one of #{allowed.keys.join(', ')}" unless allowed.key?(result[key])
    end
    LIST_KEYS.each do |key|
      value = result[key]
      unless value.is_a?(Array) && value.all? { |item| item.is_a?(String) && !item.strip.empty? && !item.include?("\n") }
        raise Invalid, "#{source}: #{key} must be a list of one-line strings"
      end
      result[key] = value.map(&:strip).uniq
    end
    { "agents" => AGENTS, "auth" => AUTH }.each do |key, allowed|
      bad = result[key] - allowed.keys
      raise Invalid, "#{source}: #{key} may only list #{allowed.keys.join(', ')}" unless bad.empty?
    end
    bad_hosts = result["check_hosts"].grep_v(/\A[a-z0-9]([a-z0-9.-]*[a-z0-9])?\z/i)
    raise Invalid, "#{source}: check_hosts must be host names: #{bad_hosts.join(', ')}" unless bad_hosts.empty?
    %w[memory personal_data modify_existing].each do |key|
      raise Invalid, "#{source}: #{key} must be true or false" unless [true, false].include?(result[key])
    end
    { "project" => 80, "description" => 600, "architecture" => 4000, "constraints" => 4000 }.each do |key, limit|
      raise Invalid, "#{source}: #{key} must be text" unless result[key].is_a?(String)

      result[key] = Vibedevbox::Context.clean_text(%w[architecture constraints].include?(key) ? "requirements" : "audience",
                                                   result[key], source)
      raise Invalid, "#{source}: #{key} is longer than #{limit} characters" if result[key].length > limit
    end
    result
  end

  def from_file(path, defaults)
    data = YAML.safe_load_file(path) || {}
    raise Invalid, "#{path}: expected a mapping of answers" unless data.is_a?(Hash)

    validate(data.transform_keys(&:to_s), defaults, path)
  rescue Psych::Exception, SystemCallError => e
    raise Invalid, "#{path}: #{e.message}"
  end

  def lines(text) = text.split("\n").map(&:strip).reject(&:empty?)

  def ask(root, defaults, detected)
    c = Vibedevbox::Context
    puts "Setting up #{root} for agents. Nothing is written until you confirm the plan at the end."
    puts "Found: #{detected[:technologies].empty? ? 'no known build files' : detected[:technologies].join(', ')}."
    answers = {
      "project" => c.gum_input("Project name", defaults["project"], 80),
      "description" => c.gum_input("What is it, in one sentence?", "", 600),
      "kind" => c.gum_choose("What kind of project is it?", KINDS).first,
      "architecture" => c.gum("write", "--header", "Its architecture: main parts, how they talk, what must not change " \
                                                   "(Enter to finish, Ctrl+J for a new line)", "--char-limit", "4000").strip,
      "checks" => lines(c.gum("write", "--header", "Commands that verify a change, one per line, in order " \
                                                   "(Ctrl+J for a new line, Enter to finish)",
                              "--value", defaults["checks"].join("\n"), "--char-limit", "4000")),
      "protected" => lines(c.gum("write", "--header", "Files agents must not change: checks, CI, dependencies " \
                                                      "(globs, one per line)",
                                 "--value", defaults["protected"].join("\n"), "--char-limit", "4000")),
      "confidentiality" => c.gum_choose("Who may see this code?", CONFIDENTIALITY).first,
      "agents" => c.gum_choose("Which AI agents are approved for this code? (x to select; none is a valid answer)",
                               AGENTS, many: true),
      "auth" => c.gum_choose("Which logins may the loop use? (x to select)", AUTH, many: true,
                             selected: [AUTH["box"], AUTH["key"]]),
      "memory" => gum_yes?("Keep agent memory for this project in the box (~/.vibedevbox/memory)?", false),
      "check_hosts" => lines(c.gum("write", "--header", "Hosts the checks must reach, such as a package registry " \
                                                        "(one per line; empty for none)", "--char-limit", "2000")),
      "personal_data" => gum_yes?("Does it handle personal data?", false),
      "constraints" => c.gum("write", "--header", "Other rules from your organization (Enter to finish)",
                             "--char-limit", "4000").strip
    }
    validate(answers, defaults, "answers")
  end

  def gum_yes?(question, default)
    system("gum", "confirm", *(default ? [] : ["--default=false"]), "--", question).tap do |ok|
      raise Interrupt if ok.nil? || $?.exitstatus > 1
    end
  end

  # --- The plan -------------------------------------------------------------------

  # kind: :create, :append, :rename (content is the old path), :skill, :link
  # (content is the link's target) or :keep. Only :append and :rename touch an
  # existing file, and only with the developer's consent.
  Action = Struct.new(:kind, :path, :content, :reason)

  def plan(root, answers, detected, state = nil)
    actions = []
    create = lambda do |path, content|
      actions << (exists?(root, path) ? Action.new(:keep, path, nil, "exists; left as it is") : Action.new(:create, path, content))
    end
    subs = substitutions(root, answers, detected)
    render = ->(text) { text.gsub(Regexp.union(subs.keys), subs) }

    if exists?(root, LEGACY_CONFIG) && !exists?(root, CONFIG)
      actions << consented(answers, Action.new(:rename, CONFIG, LEGACY_CONFIG),
                           "#{LEGACY_CONFIG} is its name before the rename; the loop still reads it")
    else
      create.call(CONFIG, config(answers))
    end
    GENERIC.each do |name|
      text = File.read(File.join(TEMPLATES, "root", ".constitution", "#{name}.md")).gsub("__NAME__", answers["project"])
      text = only_present_skills(text, skills(answers, detected)) if name == "SKILL_ROUTING"
      create.call(".constitution/#{name}.md", text)
    end
    LIBRARY.each do |path|
      text = File.read(File.join(TEMPLATES, "root", ".knowledge-library", path)).gsub("__NAME__", answers["project"])
      create.call(".knowledge-library/#{path}", text)
    end
    %w[ARCHITECTURE VERIFICATION DOCUMENTS ORGANIZATION].each do |name|
      create.call(".constitution/#{name}.md", render.call(File.read(File.join(TEMPLATES, "init", ".constitution", "#{name}.md"))))
    end
    section = File.read(File.join(TEMPLATES, "init", "agents_section.md"))
    agents = read(root, "AGENTS.md")
    if agents.nil?
      create.call("AGENTS.md", render.call(File.read(File.join(TEMPLATES, "init", "AGENTS.md"))).sub("__SECTION__", section))
    elsif agents.include?(MARK) || agents.include?(LEGACY_MARK)
      actions << Action.new(:keep, "AGENTS.md", nil, "already has a VibeDevBox section")
    else
      actions << consented(answers, Action.new(:append, "AGENTS.md", "\n#{section}"), "has its own instructions")
    end
    claude = read(root, "CLAUDE.md")
    if claude.nil?
      create.call("CLAUDE.md", "@AGENTS.md\n")
    elsif claude.include?("AGENTS.md")
      actions << Action.new(:keep, "CLAUDE.md", nil, "already refers to AGENTS.md")
    else
      actions << consented(answers, Action.new(:append, "CLAUDE.md", "\n@AGENTS.md\n"), "has its own instructions")
    end
    [".claude/settings.json", ".codex/config.toml", ".codex/rules/default.rules"].each do |path|
      create.call(path, File.read(File.join(TEMPLATES, "init", path)))
    end
    %w[reviewer researcher verifier].each do |agent|
      create.call(".claude/agents/#{agent}.md", File.read(File.join(TEMPLATES, "root", ".claude", "agents", "#{agent}.md")))
      create.call(".codex/agents/#{agent}.toml", File.read(File.join(TEMPLATES, "root", ".codex", "agents", "#{agent}.toml")))
    end
    skills(answers, detected).each do |skill|
      actions << (exists?(root, ".agents/skills/#{skill}") ? Action.new(:keep, ".agents/skills/#{skill}/", nil, "a skill of that name exists") : Action.new(:skill, ".agents/skills/#{skill}/", skill))
      actions << Action.new(:link, ".claude/skills/#{skill}", "../../.agents/skills/#{skill}") unless exists?(root, ".claude/skills/#{skill}")
    end
    # The project's own skills, made visible to the agent that does not see them yet.
    Vibedevbox::Baseline.skills(root).each do |skill|
      other = { ".claude/skills" => ".agents/skills", ".agents/skills" => ".claude/skills" }[File.dirname(skill[:path])]
      next if other.nil? || exists?(root, "#{other}/#{skill[:name]}")
      next if actions.any? { |a| a.kind == :link && a.path == "#{other}/#{skill[:name]}" }

      actions << Action.new(:link, "#{other}/#{skill[:name]}", "../../#{skill[:path]}")
    end
    if state && %i[initialize migrate].include?(state.name)
      create.call(baseline_path, Vibedevbox::Baseline.report(root, detected, answers, state))
    end
    actions
  end

  def baseline_path = ".knowledge-library/research/#{Date.today.iso8601}-baseline.md"

  def consented(answers, action, why)
    answers["modify_existing"] ? action : Action.new(:keep, action.path, nil, "#{why}; not changed (see below)")
  end

  def skills(answers, detected)
    library = Dir.children(File.join(TEMPLATES, "root", ".agents", "skills")).select do |name|
      File.directory?(File.join(TEMPLATES, "root", ".agents", "skills", name))
    end
    chosen = library - STACK_SKILLS - PRIVACY_SKILLS
    chosen += detected[:skills] & library
    chosen += PRIVACY_SKILLS & library if answers["personal_data"]
    chosen.sort
  end

  # Drops the rows of the routing table whose skills this project did not get.
  def only_present_skills(text, present)
    text.lines.reject do |line|
      next false unless line.start_with?("| ") && !line.start_with?("| The work", "| ---")

      named = line.split("|")[2].to_s.scan(/`([a-z-]+)`/).flatten
      !named.empty? && named.none? { |skill| present.include?(skill) }
    end.join
  end

  def config(answers)
    data = {
      "version" => 1, "project" => answers["project"], "checks" => answers["checks"],
      "protected" => answers["protected"], "agents" => answers["agents"], "auth" => answers["auth"],
      "memory" => answers["memory"], "check_hosts" => answers["check_hosts"]
    }
    "# Read by `vibedevbox loop`; written by `vibedevbox init`. Agents cannot change it.\n" \
      "# checks run in order after each step of an agent; protected are paths (globs) agents may not change;\n" \
      "# agents and auth are what the organization approved; memory keeps agent memory in the box.\n" +
      YAML.dump(data).delete_prefix("---\n")
  end

  def code_list(items, empty) = items.empty? ? empty : items.map { |item| "- `#{item}`" }.join("\n")

  def substitutions(root, answers, detected)
    docs = documents(root).map { |path| "- `#{path}`#{%w[AGENTS.md CLAUDE.md GEMINI.md .cursorrules .github/copilot-instructions.md].include?(path) ? ': existing agent instructions; they stay authoritative' : ''}" }
    {
      "__PROJECT__" => answers["project"],
      "__DESCRIPTION__" => answers["description"].empty? ? "[FILL IN] what this project is." : answers["description"],
      "__KIND__" => KINDS.fetch(answers["kind"]),
      "__ARCHITECTURE__" => answers["architecture"].empty? ? "[FILL IN] main parts, how they talk, what must not change." : answers["architecture"],
      "__TECHNOLOGIES__" => detected[:technologies].empty? ? "none recognized" : detected[:technologies].join(", "),
      "__DECISIONS__" => decisions_place(root),
      "__CHECKS__" => answers["checks"].empty? ? "None recorded yet: `vibedevbox loop` refuses to run until `checks` in `.vibedevbox.yml` lists at least one." : answers["checks"].each_with_index.map { |cmd, i| "#{i + 1}. `#{cmd}`" }.join("\n"),
      "__PROTECTED__" => code_list(ALWAYS_PROTECTED + answers["protected"], ""),
      "__DOCUMENTS__" => docs.empty? ? "No documentation was found besides this file." : docs.join("\n"),
      "__CONFIDENTIALITY__" => CONFIDENTIALITY.fetch(answers["confidentiality"]),
      "__AGENTS__" => answers["agents"].empty? ? "none yet (`vibedevbox loop` refuses to start)" : answers["agents"].map { |a| AGENTS[a] }.join(", "),
      "__AUTH__" => answers["auth"].empty? ? "none" : answers["auth"].map { |a| AUTH[a] }.join("; "),
      "__MEMORY__" => answers["memory"] ? "kept for this project only, in the box's home (~/.vibedevbox/memory)." : "off: nothing from a run is kept outside the repository.",
      "__HOSTS__" => answers["check_hosts"].empty? ? "none" : answers["check_hosts"].join(", "),
      "__CONSTRAINTS__" => answers["constraints"].empty? ? "" : "Other rules:\n\n#{answers['constraints']}"
    }
  end

  def describe(actions)
    skills = actions.select { |a| a.kind == :skill }.map(&:content)
    # Links to the skills init adds are summed up with them; links that make the
    # project's own skills visible to the other agent are listed.
    ours = skills.map { |skill| "../../.agents/skills/#{skill}" }
    lines = actions.reject { |a| a.kind == :skill || (a.kind == :link && ours.include?(a.content)) }.map do |a|
      case a.kind
      when :create then "  create  #{a.path}"
      when :append then "  append  #{a.path} (a marked section at the end)"
      when :rename then "  rename  #{a.content} to #{a.path} (content unchanged)"
      when :link then "  link    #{a.path} -> #{a.content}"
      else "  keep    #{a.path}: #{a.reason}"
      end
    end
    lines << "  create  .agents/skills/ (#{skills.size} skills, linked from .claude/skills/): #{skills.join(', ')}" unless skills.empty?
    lines.join("\n")
  end

  def changes?(actions) = actions.any? { |a| a.kind != :keep }

  # Creates only what does not exist, appends only behind a marker and renames
  # only with consent, so a run that stops halfway is finished by running again.
  # The configuration is written last: the loop refuses a repository without it.
  def apply(root, actions)
    actions = actions.reject { |a| a.kind == :keep }
    duplicated = actions.group_by(&:path).select { |_, same| same.size > 1 }.keys
    raise Invalid, "the plan names #{duplicated.join(', ')} more than once; nothing was written" unless duplicated.empty?

    written = []
    directories = []
    begin
      actions.sort_by { |a| [CONFIG].include?(a.path) ? 1 : 0 }.each do |a|
        full = File.join(root, a.path)
        inside!(root, full)
        dir = File.dirname(full)
        missing = []
        until File.exist?(dir) || File.symlink?(dir)
          missing << dir
          dir = File.dirname(dir)
        end
        directories.concat(missing)
        FileUtils.mkdir_p(File.dirname(full))
        case a.kind
        when :create then File.open(full, File::WRONLY | File::CREAT | File::EXCL) { |file| file.write(a.content) }
        when :append then File.open(full, "a") { |file| file.write(a.content) }
        when :rename
          raise Invalid, "#{a.path} appeared while init ran; nothing was renamed" if exists?(root, a.path)

          File.rename(File.join(root, a.content), full)
        when :skill then FileUtils.cp_r(File.join(TEMPLATES, "root", ".agents", "skills", a.content), full.chomp("/"))
        when :link then File.symlink(a.content, full)
        end
        written << full if %i[create skill link].include?(a.kind)
      end
    rescue StandardError, Interrupt => e
      # A run that stops removes the files and links it added, so the next run starts from what
      # the developer had. Appends and renames needed consent and are left, and named.
      written.reverse_each { |path| FileUtils.rm_rf(path) }
      directories.uniq.sort_by { |dir| -dir.length }.each { |dir| Dir.rmdir(dir) if File.directory?(dir) && Dir.empty?(dir) rescue nil }
      changed = actions.select { |a| %i[append rename].include?(a.kind) }.map(&:path)
      note = changed.empty? ? "" : " Changed with your consent and left as they are: #{changed.join(', ')}."
      raise e unless e.is_a?(StandardError)

      raise Invalid, "#{e.message} The files and links init had added were removed.#{note}" if e.is_a?(SystemCallError)

      raise
    end
    notice = File.join(TEMPLATES, "root", ".agents", "skills", "NOTICE.md")
    target = File.join(root, ".agents", "skills", "NOTICE.md")
    FileUtils.cp(notice, target) if File.directory?(File.dirname(target)) && !File.exist?(target)
  end

  # A directory of the repository may be a link to somewhere else (.agents to a
  # shared folder); init writes only inside the repository.
  def inside!(root, full)
    dir = File.dirname(full)
    dir = File.dirname(dir) until File.exist?(dir)
    return if "#{File.realpath(dir)}/".start_with?("#{File.realpath(root)}/")

    raise Invalid, "#{full.delete_prefix("#{root}/")} would be written outside the repository (through #{dir}); nothing more was written"
  end

  def git_root!(root)
    git = IO.popen(["git", "-C", root, "rev-parse", "--show-toplevel"], err: File::NULL, &:read).strip
    raise Invalid, "#{root} is not a Git repository: run `git init` first" if git.empty?
    raise Invalid, "run it at the repository's root: #{git}" unless File.realpath(git) == root
  end

  # Inspect, classify (done by the caller), collect context, plan, approve,
  # apply, verify, report. +state+ is a Vibedevbox::Classify::State.
  def run(directory, state, answers_file:, no_input:, interactive:, dry_run: false)
    root = File.realpath(directory)
    git_root!(root)
    detected = detect(root)
    base = defaults(root, detected)
    asking = interactive && !no_input && !answers_file && !dry_run
    answers = if answers_file then from_file(answers_file, base)
              elsif asking && %i[initialize migrate].include?(state.name) then ask(root, base, detected)
              else validate({}, base, "defaults")
              end
    actions = plan(root, answers, detected, state)
    operation = state.name == :configured ? (changes?(actions) ? "Recovery" : "Verification") : state.operation
    puts "#{operation} of #{root}:", describe(actions)
    return puts("\nDry run: nothing was written.") if dry_run
    unless changes?(actions)
      puts "", "Nothing to change: the setup is complete.", report(answers, actions, verify: false)
      return
    end
    exit(130) if asking && !gum_yes?("Write these files?", true)

    apply(root, actions)
    left = plan(root, answers, detected).select { |a| %i[create skill link].include?(a.kind) }
    raise Invalid, "verification failed: still missing #{left.map(&:path).join(', ')}" unless left.empty?

    puts "", report(answers, actions)
  end

  # A generated project has its setup from the templates; init does not redo it.
  # It checks the parts the loop and research rely on and names what is left from
  # before the rename, without changing anything.
  GENERATED = %w[AGENTS.md CLAUDE.md .constitution/PRINCIPLES.md .constitution/SKILL_ROUTING.md .constitution/LOOP.md
                 .constitution/RESEARCH.md .knowledge-library/README.md .agents/skills .claude/agents .codex/agents
                 api/bin/checks app/tool/checks].freeze

  def verify_generated(root)
    missing = GENERATED.reject { |path| exists?(root, path) }
    legacy = %w[AGENTS.md README.md script/dev script/e2e api/config/database.yml].select do |path|
      (read(root, path) || "").include?("saasdevbox")
    end
    puts "Verification of #{root}:"
    GENERATED.each { |path| puts "  #{missing.include?(path) ? 'missing' : 'ok     '} #{path}" }
    unless legacy.empty?
      puts "", "Generated before the rename to VibeDevBox: #{legacy.join(', ')} name saasdevbox. They keep working " \
               "(the old commands and ~/.saasdevbox remain; decision 0024). Nothing was changed."
    end
    return puts("", "Nothing to change: the parts research and the loop use are in place.") if missing.empty?

    raise Invalid, "missing in a generated project: #{missing.join(', ')}. init does not regenerate them: restore " \
                   "them from Git (git checkout -- PATH) or copy them from a new project"
  end

  def report(answers, actions, verify: true)
    notes = []
    notes << "Verified: every planned file is in place." if verify
    kept = actions.select { |a| a.kind == :keep && a.reason.include?("not changed") }
    unless kept.empty?
      notes << "Not changed without your consent: #{kept.map(&:path).join(', ')}. To change them, run again with " \
               "modify_existing: true in an answers file, or make the change by hand."
    end
    notes << "No verification command: add `checks` to #{CONFIG} before using `vibedevbox loop`." if answers["checks"].empty?
    notes << "No AI agent approved: add `agents` to #{CONFIG} before using `vibedevbox loop`." if answers["agents"].empty?
    notes << "Review the new files and commit them: the loop's agents only see committed files." if verify
    notes.join("\n")
  end
end
