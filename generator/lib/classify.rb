# frozen_string_literal: true

# What `vibedevbox init` finds at a path, from files that are there to see, before
# anything is written. Each state names the operation and lists its evidence, so
# the developer can check the reasoning. When the files fit more than one reading,
# the state is ambiguous and lists the choices instead of picking one.
module Vibedevbox; end

module Vibedevbox::Classify
  # Files and directories that agent tools read for instructions, rules, skills or
  # subagents. Not exhaustive: a project may use a tool not listed here.
  AGENT_ARTIFACTS = %w[
    AGENTS.md CLAUDE.md CLAUDE.local.md GEMINI.md .gemini .cursorrules .cursor .windsurfrules .windsurf .clinerules
    .roo .kiro .continue .junie .aider.conf.yml CONVENTIONS.md .github/copilot-instructions.md .github/instructions
    .github/prompts .amazonq .claude .codex .agents
  ].freeze
  CONFIG = ".vibedevbox.yml"
  LEGACY_CONFIG = ".saasdevbox.yml"
  # Written by creation when it starts and removed when it ends: still there, the
  # run was killed before it could clean up after itself.
  INCOMPLETE = ".vibedevbox-incomplete"
  # Files that only VibeDevBox writes; one of them without the configuration file
  # means an earlier init stopped before the end.
  OWN = %w[.constitution/LOOP.md .constitution/RESEARCH.md .constitution/PARANOID_ROUTING.md .knowledge-library/README.md].freeze
  MARKS = ["<!-- vibedevbox:begin", "<!-- saasdevbox:begin"].freeze

  OPERATIONS = {
    create: "Creation", initialize: "Initialization", migrate: "Migration", update: "Update",
    configured: "Verification or recovery", generated: "Verification of a generated project", interrupted: "Recovery"
  }.freeze

  State = Struct.new(:name, :evidence, :choices, keyword_init: true) do
    def ambiguous? = !choices.empty?
    def operation = OPERATIONS.fetch(name, "Undecided")
  end

  module_function

  def present?(root, path) = File.exist?(File.join(root, path)) || File.symlink?(File.join(root, path))

  def state(name, evidence, choices = []) = State.new(name: name, evidence: evidence, choices: choices)

  # The repository that contains +dir+, if any.
  def enclosing_repository(dir)
    top = IO.popen(["git", "-C", dir, "rev-parse", "--show-toplevel"], err: File::NULL, &:read).strip
    top.empty? ? nil : top
  rescue SystemCallError # no git here; creation reports the missing tools
    nil
  end

  def creation(path, evidence)
    outer = enclosing_repository(File.directory?(path) ? path : File.dirname(path))
    evidence << "it is inside the Git repository #{outer}; the new project gets a repository of its own" if outer
    state(:create, evidence)
  end

  def call(path)
    unless present?(File.dirname(path), File.basename(path))
      return creation(path, ["#{path} does not exist"]) if File.directory?(File.dirname(path))

      return state(:missing_parent, ["the parent directory #{File.dirname(path)} does not exist"])
    end
    return state(:not_a_directory, ["#{path} is not a directory"]) unless File.directory?(path)

    entries = Dir.children(path).sort
    return creation(path, ["#{path} is an empty directory"]) if entries.empty?
    if entries.include?(INCOMPLETE)
      return state(:interrupted, ["#{INCOMPLETE} is there: a creation started here and did not finish",
                                  "entries: #{entries.join(', ')}"])
    end

    configs = [CONFIG, LEGACY_CONFIG].select { |name| present?(path, name) }
    if configs.size == 2
      return state(:conflict, ["both #{CONFIG} and #{LEGACY_CONFIG} exist; the loop reads #{CONFIG}",
                               "keep one of them (compare and merge them by hand), then run init again"])
    end
    generated = %w[.constitution api app].all? { |dir| File.directory?(File.join(path, dir)) }
    if generated && configs.empty?
      return state(:generated, [".constitution/, api/ and app/ exist: a project created by `vibedevbox init` (or `new` before it)"])
    end
    return state(:update, ["#{LEGACY_CONFIG} exists: set up before the rename to VibeDevBox"]) if configs == [LEGACY_CONFIG]
    return state(:configured, ["#{CONFIG} exists"]) if configs == [CONFIG]

    own = OWN.select { |file| present?(path, file) }
    marked = %w[AGENTS.md CLAUDE.md].select do |file|
      full = File.join(path, file)
      File.file?(full) && MARKS.any? { |mark| File.read(full, encoding: "UTF-8", invalid: :replace).include?(mark) }
    end
    unless own.empty? && marked.empty?
      evidence = own.map { |file| "#{file} exists" } + marked.map { |file| "#{file} has a VibeDevBox section" }
      return state(:configured, evidence + ["#{CONFIG} is missing: an earlier init did not finish, or it was removed"])
    end

    if entries == [".git"]
      return state(:empty_repository, ["only .git is here: an empty Git repository"], %i[create initialize])
    end

    agents = AGENT_ARTIFACTS.select { |file| present?(path, file) }
    return state(:migrate, agents.map { |file| "#{file} exists: instructions or settings for agents" }) unless agents.empty?

    files = entries - [".git"]
    state(:initialize, ["#{files.size} entries and no agent instructions: #{files.first(8).join(', ')}#{files.size > 8 ? ', ...' : ''}"])
  end
end
