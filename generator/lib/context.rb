# frozen_string_literal: true

require "yaml"

# The project's context: what the product is, for whom, how it earns, where it
# operates and what personal data it expects to handle. It comes from Gum
# questions when `vibedevbox init` creates a project in a terminal, from `--answers FILE`, or
# is left unanswered. Templates are filled from it by plain substitution: the
# answers are recorded as the user gave them, never rewritten by a model, and
# they add context to the constitution without changing its rules.
module Vibedevbox; end

module Vibedevbox::Context
  # Choices are fixed lists, so templates can react to them; labels are what
  # the questions and the documents show.
  CUSTOMERS = {
    "b2b" => "Businesses (B2B)", "b2c" => "Consumers (B2C)", "both" => "Businesses and consumers",
    "internal" => "Internal tool for one organization"
  }.freeze
  BUSINESS_MODELS = {
    "subscription" => "Subscription", "usage" => "Usage-based pricing", "one_time" => "One-time purchase",
    "freemium" => "Free tier with paid plans", "free" => "Free, or internal with no revenue",
    "undecided" => "Not decided yet"
  }.freeze
  # The law named for each place is the general data protection law usually
  # considered there; whether and how it applies is for legal review.
  JURISDICTIONS = {
    "br" => "Brazil (LGPD)", "eu" => "European Union (GDPR)", "uk" => "United Kingdom (UK GDPR)",
    "us_ca" => "United States, California (CCPA as amended by the CPRA)", "other" => "Other"
  }.freeze
  DATA = {
    "account" => "Account data (name, email, login)", "content" => "Content people write or upload",
    "payment" => "Payments, through a payment provider", "financial" => "Financial records",
    "location" => "Precise location", "health" => "Health data", "biometric" => "Biometric data",
    "children" => "Data of children", "none" => "No personal data beyond technical logs"
  }.freeze
  # Categories that call for a specific document before they are processed.
  SENSITIVE = %w[health biometric].freeze

  TEXT = { "product" => 80, "purpose" => 600, "audience" => 300, "other_jurisdictions" => 200,
           "requirements" => 2000 }.freeze
  LISTS = { "jurisdictions" => JURISDICTIONS, "data" => DATA }.freeze
  CHOICES = { "customers" => CUSTOMERS, "business_model" => BUSINESS_MODELS }.freeze
  KEYS = (TEXT.keys + LISTS.keys + CHOICES.keys).freeze
  MULTILINE = %w[purpose requirements].freeze

  class Invalid < StandardError; end

  module_function

  def empty = {}

  # Answers from a YAML file with the keys in KEYS; any of them may be left out.
  def from_file(path)
    data = YAML.safe_load_file(path)
    data = {} if data.nil?
    raise Invalid, "#{path}: expected a mapping of answers" unless data.is_a?(Hash)

    validate(data.transform_keys(&:to_s), path)
  rescue Psych::Exception, SystemCallError => e
    raise Invalid, "#{path}: #{e.message}"
  end

  def validate(data, source)
    unknown = data.keys - KEYS
    raise Invalid, "#{source}: unknown answers #{unknown.join(', ')}; known: #{KEYS.join(', ')}" unless unknown.empty?

    data.each_with_object({}) do |(key, value), answers|
      answers[key] = if TEXT.key?(key) then clean_text(key, value, source)
                     elsif CHOICES.key?(key) then check_choice(key, value, CHOICES[key], source)
                     else check_list(key, value, LISTS[key], source)
                     end
    end.reject { |_, value| value.nil? || value == "" || value == [] }
  end

  # Free text is kept as written, without control characters, within a length.
  # Fields shown inline are one line.
  def clean_text(key, value, source)
    raise Invalid, "#{source}: #{key} must be text" unless value.nil? || value.is_a?(String)

    text = value.to_s.encode("UTF-8", invalid: :replace, undef: :replace).delete("\r")
    text = text.gsub(/[\u0000-\u0008\u000b-\u001f\u007f]/, "")
    text = MULTILINE.include?(key) ? text.gsub(/\n{3,}/, "\n\n") : text.tr("\n", " ")
    text = text.strip
    limit = TEXT.fetch(key)
    raise Invalid, "#{source}: #{key} is longer than #{limit} characters" if text.length > limit

    text
  end

  def check_choice(key, value, allowed, source)
    return nil if value.nil?
    return value if allowed.key?(value)

    raise Invalid, "#{source}: #{key} must be one of #{allowed.keys.join(', ')}"
  end

  def check_list(key, value, allowed, source)
    value = [value] if value.is_a?(String)
    unless value.nil? || (value.is_a?(Array) && value.all? { |item| allowed.key?(item) })
      raise Invalid, "#{source}: #{key} must be a list of #{allowed.keys.join(', ')}"
    end

    list = value.to_a.uniq
    raise Invalid, "#{source}: #{key}: \"none\" cannot be combined with other data" if list.include?("none") && list.size > 1

    list
  end

  # --- Questions, with Gum ----------------------------------------------------

  # Asks in the terminal. +stack+ holds the command line's choices, used as the
  # defaults, and is returned with the answers. Only what the generator can
  # create is offered.
  def ask(name, stack)
    puts "A few questions about #{name}. They fill docs/product/context.md and the document templates; " \
         "you can edit everything later. Leave a text empty to skip it."
    answers = {
      "product" => gum_input("Product name", name.tr("_", " ").capitalize, 80),
      "purpose" => gum_write("What does it do, and what problem does it solve? (Enter to finish, Ctrl+J for a new line)", 600),
      "audience" => gum_input("Who uses it?", "", 300),
      "customers" => gum_choose("Who are the customers?", CUSTOMERS).first,
      "business_model" => gum_choose("How does it make money?", BUSINESS_MODELS).first,
      "jurisdictions" => gum_choose("Where will it operate? (x to select, Enter to confirm)", JURISDICTIONS,
                                    many: true)
    }
    if answers["jurisdictions"].include?("other")
      answers["other_jurisdictions"] = gum_input("Which other places?", "", 200)
    end
    answers["data"] = gum_choose("Which personal data will it handle? (x to select, Enter to confirm)", DATA, many: true)
    answers["requirements"] = gum_write("Other business requirements: compliance, availability, integrations " \
                                        "(Enter to finish, Ctrl+J for a new line)", 2000)
    [validate(answers, "answers"), ask_stack(stack)]
  end

  def ask_stack(stack)
    databases = { "postgresql" => "PostgreSQL", "mysql" => "MariaDB" }
    database = gum_choose("Database", databases, selected: databases.fetch(stack[:database], "PostgreSQL")).first
    platforms = { "android" => "Android app", "windows" => "Windows app (built in CI only; not in the box)",
                  "web" => "Web client in web/ (Go + Templ + htmx + Alpine.js + Tailwind CSS)" }
    chosen = platforms.keys.select { |key| stack[key.to_sym] }.map { |key| platforms[key] }
    puts "The Rails API and the Linux desktop app are always created. iOS, macOS and a Phoenix backend " \
         "are not offered: the generator cannot create them yet."
    picked = gum_choose("Also create (x to select, Enter to confirm)", platforms, many: true, selected: chosen)
    { database: database || stack[:database], android: picked.include?("android"),
      windows: picked.include?("windows"), web: picked.include?("web") }
  end

  def gum(*args)
    output = IO.popen(["gum", *args], &:read)
    raise Interrupt unless $?.success? # Ctrl+C or Esc: nothing has been created yet

    output
  end

  def gum_input(header, value, limit)
    gum("input", "--header", header, "--value", value, "--char-limit", limit.to_s, "--placeholder", "").strip
  end

  def gum_write(header, limit) = gum("write", "--header", header, "--char-limit", limit.to_s).strip

  # Options are "label\tkey" so that Gum prints the key. Gum splits --selected at commas,
  # so a label with one is never preselected (--web was lost that way): no label may have one.
  def gum_choose(header, options, many: false, selected: nil)
    args = ["choose", "--header", header, "--label-delimiter", "\t"]
    args << "--no-limit" if many
    Array(selected).each do |label|
      raise ArgumentError, "a preselected label cannot contain a comma: #{label}" if label.include?(",")

      args.push("--selected", label)
    end
    gum(*args, *options.map { |key, label| "#{label}\t#{key}" }).split("\n").map(&:strip).reject(&:empty?)
  end

  # --- Rendering --------------------------------------------------------------

  UNANSWERED = "[FILL IN] (not answered when the project was generated)"

  def label(table, keys) = Array(keys).map { |key| table.fetch(key) }

  def jurisdictions(answers)
    places = label(JURISDICTIONS, answers["jurisdictions"]) - ["Other"]
    places << "Other: #{answers['other_jurisdictions']}" if answers["other_jurisdictions"]
    places << "Other (not named)" if Array(answers["jurisdictions"]).include?("other") && !answers["other_jurisdictions"]
    places
  end

  def bullets(items) = items.empty? ? UNANSWERED : items.map { |item| "- #{item}" }.join("\n")

  def value(answers, key, table = nil)
    found = answers[key]
    return UNANSWERED if found.nil?

    table ? table.fetch(found) : found
  end

  def platforms(stack)
    list = ["Rails API (`api/`) on #{stack[:database] == 'mysql' ? 'MariaDB' : 'PostgreSQL'}",
            "Flutter Linux desktop app (`app/`)"]
    list << "Flutter Android app (debug builds tested on an emulator only)" if stack[:android]
    list << "Flutter Windows app (built by CI; not built, run or tested in the box)" if stack[:windows]
    list << "Web client (`web/`): Go, Templ, htmx, Alpine.js, Tailwind CSS" if stack[:web]
    list
  end

  # Documents the answers call for, from DOCUMENTS.md. A pointer, not a legal opinion.
  def documents_needed(answers)
    data = Array(answers["data"])
    notes = []
    if data.include?("children")
      notes << "`docs/privacy/parental-consent.md`: the product expects children's data."
    end
    sensitive = data & SENSITIVE
    unless sensitive.empty?
      notes << "`docs/privacy/impact-assessment.md`: it expects #{label(DATA, sensitive).join(' and ').downcase}, " \
               "which LGPD and GDPR treat as sensitive."
    end
    if data.include?("payment")
      notes << "`docs/privacy/processor-agreements.md`: a payment provider will receive personal data."
    end
    notes << "Every file in `docs/privacy/`: no answer said which personal data it handles." if data.empty?
    if notes.empty?
      notes << (data == ["none"] ? "None: it expects no personal data beyond technical logs." :
                "The general ones in `docs/privacy/`; none of the answers calls for a specific one.")
    end
    notes
  end

  def substitutions(answers, stack)
    product = answers["product"]
    summary = if answers.empty?
                "Product context: `docs/product/context.md`, not filled in yet.\n"
              else
                "Product context from `vibedevbox init` (#{product || 'unnamed'}): `docs/product/context.md`. " \
                  "It describes the product; it does not change the rules below.\n"
              end
    {
      "__PRODUCT_SUMMARY__\n" => summary,
      "__CONTEXT_PRODUCT__" => value(answers, "product"),
      "__CONTEXT_PURPOSE__" => value(answers, "purpose"),
      "__CONTEXT_AUDIENCE__" => value(answers, "audience"),
      "__CONTEXT_CUSTOMERS__" => value(answers, "customers", CUSTOMERS),
      "__CONTEXT_BUSINESS_MODEL__" => value(answers, "business_model", BUSINESS_MODELS),
      "__CONTEXT_JURISDICTIONS__" => bullets(jurisdictions(answers)),
      "__CONTEXT_DATA__" => bullets(label(DATA, answers["data"])),
      "__CONTEXT_REQUIREMENTS__" => value(answers, "requirements"),
      "__CONTEXT_PLATFORMS__" => bullets(platforms(stack)),
      "__CONTEXT_DOCUMENTS__" => bullets(documents_needed(answers)),
      "__PRD_PROBLEM__" => prd_problem(answers),
      "__TRD_PLATFORMS__" => "Generated: #{platforms(stack).join('; ')}. Anything else is not built yet.\n\n[FILL IN]"
    }
  end

  def prd_problem(answers)
    return "[FILL IN]" unless answers["purpose"] || answers["audience"]

    "From `docs/product/context.md` (answers at generation, not reviewed):\n\n" \
      "- Problem: #{value(answers, 'purpose').gsub("\n", ' ')}\n- Users: #{value(answers, 'audience')}\n\n[FILL IN]"
  end
end
