# frozen_string_literal: true

require "date"
require_relative "classify"

# The baseline `vibedevbox init` records when it sets up an existing repository:
# what was there (commit, technologies, proposed checks, CI), the agent setup it
# found (instructions, skills, subagents, rules), earlier decisions and research,
# and lines that may conflict with the constitution. It only reads files and
# reports; it decides nothing. Earlier conclusions stay what they were, documented
# claims, until research checks them.
module Vibedevbox::Baseline
  KNOWLEDGE = %w[
    docs/adr docs/decisions doc/adr doc/decisions adr decisions docs/rfcs rfcs docs/research research experiments
    benchmarks bench docs/benchmarks
  ].freeze
  INSTRUCTIONS = %w[AGENTS.md CLAUDE.md CLAUDE.local.md GEMINI.md .cursorrules .windsurfrules .clinerules CONVENTIONS.md
                    .github/copilot-instructions.md].freeze
  RULE_GLOBS = %w[.cursor/rules/** .github/instructions/** .windsurf/rules/** .roo/rules*/** .kiro/steering/**
                  .amazonq/rules/** .junie/guidelines.md .clinerules/**].freeze
  # Lines in a project's own instructions that may contradict the constitution.
  # A match is a candidate for the developer to read, not a finding.
  CONFLICTS = {
    /--no-verify\b/ => "skips Git hooks, which may hold checks",
    /dangerously-skip-permissions|dangerously-bypass|--yolo\b|bypass(es)?\s+(the\s+)?(approval|sandbox)/i =>
      "runs an agent without its prompts; the loop does that only inside ai-jail",
    /\bgit push\b|\bforce[- ]push|push (directly )?to (main|master)/i => "pushes; the constitution leaves pushing to the developer",
    /commit (directly )?(to|on) (main|master)/i => "commits to the main branch; the loop works on its own branch",
    /\bskip(ping)?\s+(the\s+)?(tests|checks|lint)|without (running )?(the\s+)?(tests|checks)|disable (the\s+)?(tests|checks|lint)/i =>
      "weakens verification; the constitution requires the checks to pass"
  }.freeze
  OUR_SUBAGENTS = %w[reviewer researcher verifier].freeze

  module_function

  def present?(root, path) = Vibedevbox::Classify.present?(root, path)

  # A file of the repository, not one a link leads to elsewhere: what matches is
  # copied into a report that gets committed.
  def text(root, path)
    full = File.join(root, path)
    return nil unless File.file?(full) && !File.symlink?(full) && File.size(full) < 1_000_000
    return nil unless File.realpath(full).start_with?("#{File.realpath(root)}/")

    File.read(full, encoding: "UTF-8", invalid: :replace)
  end

  def glob(root, pattern) = Dir.glob(pattern, File::FNM_DOTMATCH, base: root).reject { |p| p.end_with?("/.", "/..") }.sort

  def skills(root)
    { ".claude/skills" => "Claude Code", ".agents/skills" => "Codex and others", ".codex/skills" => "Codex (older layout)" }
      .flat_map do |dir, tool|
        glob(root, "#{dir}/*/SKILL.md").map { |file| { name: file.split("/")[-2], path: File.dirname(file), tool: tool } }
      end
  end

  def subagents(root) = glob(root, ".claude/agents/*.md") + glob(root, ".codex/agents/*.toml")

  def rules(root) = RULE_GLOBS.flat_map { |pattern| glob(root, pattern) }.select { |p| File.file?(File.join(root, p)) }.uniq

  def instructions(root) = INSTRUCTIONS.select { |path| File.file?(File.join(root, path)) }

  def knowledge(root) = KNOWLEDGE.select { |dir| File.directory?(File.join(root, dir)) }

  # [file, line number, line, why] for each line that may contradict the constitution.
  def conflicts(root)
    found = (instructions(root) + rules(root)).flat_map do |path|
      (text(root, path) || "").lines.each_with_index.filter_map do |line, index|
        CONFLICTS.find { |pattern, _| line.match?(pattern) }&.then { |_, why| [path, index + 1, line.strip[0, 200], why] }
      end
    end
    claude = text(root, "CLAUDE.md")
    if claude && present?(root, "AGENTS.md") && !claude.include?("AGENTS.md") && claude.strip.size > 0
      found << ["CLAUDE.md", nil, "", "has instructions of its own and does not refer to AGENTS.md: two sources that can disagree"]
    end
    subagents(root).each do |path|
      name = File.basename(path, ".*")
      next unless OUR_SUBAGENTS.include?(name)

      found << [path, nil, "", "has the name of a VibeDevBox subagent; yours is kept and the routing will call it"]
    end
    found
  end

  def git(root, *args) = IO.popen(["git", "-C", root, *args], err: File::NULL, &:read).strip

  def report(root, detected, answers, state)
    head = git(root, "rev-parse", "--short", "HEAD")
    dirty = git(root, "status", "--porcelain").lines.size
    found_skills = skills(root)
    found_conflicts = conflicts(root)
    lines = []
    lines << "# Baseline when VibeDevBox was set up"
    lines << ""
    lines << "Written by `vibedevbox init` on #{Date.today.iso8601} (#{state.operation.downcase}). It records what the repository " \
             "had before the setup, so that later work can be compared with it. Status words are those of " \
             "[RESEARCH.md](../../.constitution/RESEARCH.md): what is listed was **Observed** (the files exist); nothing here " \
             "was run, and earlier conclusions are **Documented**, not verified."
    lines << ""
    lines << "## Repository"
    lines << ""
    lines << "- Commit: #{head.empty? ? 'none yet' : "`#{head}`"}; #{dirty} uncommitted #{dirty == 1 ? 'change' : 'changes'} at setup."
    lines << "- Technologies recognized from build files: #{detected[:technologies].empty? ? 'none' : detected[:technologies].join(', ')}."
    lines << "- Checks recorded in `.vibedevbox.yml` (proposed from build files or given by the developer; **not run by init**: " \
             "`vibedevbox loop` runs them in its jail before the agent starts, and stops if they already fail):"
    lines << (answers["checks"].empty? ? "  none" : answers["checks"].map { |c| "  - `#{c}`" }.join("\n"))
    ci = %w[.github/workflows .gitlab-ci.yml .circleci Jenkinsfile .buildkite azure-pipelines.yml].select { |p| present?(root, p) }
    lines << "- Continuous integration: #{ci.empty? ? 'none found' : ci.map { |p| "`#{p}`" }.join(', ')} (protected from agents, unchanged)."
    lines << ""
    lines << "## Agent setup found"
    lines << ""
    lines << "Kept as it is. The project's own instructions stay authoritative; the constitution adds to them."
    lines << ""
    lines << list("Instruction files", instructions(root))
    lines << list("Rule files", rules(root))
    lines << list("Skills", found_skills.map { |s| "#{s[:path]}/ (#{s[:tool]})" })
    lines << list("Subagents", subagents(root))
    lines << ""
    lines << "## Earlier decisions and research"
    lines << ""
    places = knowledge(root)
    lines << if places.empty?
               "None found in the usual places (#{KNOWLEDGE.first(6).join(', ')}, ...)."
             else
               "Left where they are and not copied. Their conclusions are **Documented**: they become Tested, Measured " \
                 "or Validated only through `vibedevbox research` with evidence.\n\n#{places.map { |p| "- `#{p}/`" }.join("\n")}"
             end
    lines << ""
    lines << "## Possible conflicts with the constitution"
    lines << ""
    lines << if found_conflicts.empty?
               "No line matched the patterns init looks for. Patterns find wording, not meaning: read the instructions too."
             else
               "Each line matched a pattern; read it and decide. Init changed none of them.\n\n" +
                 found_conflicts.map { |file, number, line, why| "- `#{file}#{number ? ":#{number}" : ''}`: #{why}#{line.empty? ? '' : " (`#{line.gsub('`', "'")}`)"}" }.join("\n")
             end
    lines << ""
    lines << "## Next"
    lines << ""
    lines << "- Review this file and what init wrote, then commit them: agents see only committed files."
    lines << "- For a proposal that maps the instructions above onto `.constitution/` (which rules duplicate, contradict or " \
             "extend it), ask research, which writes only `.knowledge-library/` and changes nothing else:"
    lines << ""
    lines << "  ```bash"
    lines << "  vibedevbox research --agent claude \"Compare the agent instructions listed in " \
             ".knowledge-library/research/#{Date.today.iso8601}-baseline.md with .constitution/ and propose, rule by rule, " \
             "what to keep, merge or drop\""
    lines << "  ```"
    lines << ""
    lines << "- Debts found here are not fixed by init; `vibedevbox loop` implements an objective you approve."
    lines.join("\n") + "\n"
  end

  def list(title, items)
    items.empty? ? "- #{title}: none." : "- #{title}:\n#{items.map { |item| "  - `#{item}`" }.join("\n")}"
  end
end
