#!/usr/bin/env bash
# Runs inside the test image: generates a project, checks that its checks pass as
# generated, then introduces one defect at a time and requires the checks to fail,
# in the step that is meant to catch it. Not part of test/pilot.sh: the app matrix
# takes about 25 minutes.
#   test/defects_test.sh api|app     (DATABASES=postgresql by default)
# With OVERLAP=1 every tool runs on its own for every defect, instead of stopping at the
# first failure, to show which tools catch which defect. ONLY=regex limits the defects.
# TIMES=1 times each tool on the clean project. None of OVERLAP, ONLY or TIMES is passed into a container by default: set them inside it.
set -u
part=${1:?usage: defects_test.sh api|app}
engine=${DATABASES:-postgresql}
engine=${engine%% *}
name=defects_$$
work=$(mktemp -d)
trap 'for s in development test; do vibedevbox-db drop "$engine" "${name}_$s" >/dev/null 2>&1 || true; done; rm -rf "$work"' EXIT
fail=0
rows=()

vibedevbox new "$name" --dir "$work" --database "$engine" >"$work/generate.log" 2>&1 || { cat "$work/generate.log"; exit 1; }
project=$work/$name
cd "$project" || exit 1
git add -A && git -c user.name=t -c user.email=t@t commit -qm base

# Appends code to the class or module in FILE (before its last line, `end`).
add_to_class() { sed -i '$ d' "$1"; printf '%s\nend\n' "$2" >>"$1"; }

run_checks() { # prints the failing step on the last line; returns the checks' status
  local out status
  case $part in
    api) out=$(cd api && bin/checks 2>&1); status=$? ;;
    app) out=$(cd app && tool/checks 2>&1); status=$? ;;
  esac
  printf '%s\n' "$out" >"$work/last.log"
  printf '%s\n' "$(grep '^==> ' "$work/last.log" | tail -1)"
  return "$status"
}

# Ignored files stay after `git clean`; the ones a check writes must not reach the next defect.
license_file() { echo "$HOME/.pub-cache/hosted/pub.dev/$(ls "$HOME/.pub-cache/hosted/pub.dev" | grep '^timezone-' | head -1)/LICENSE"; }
reset() {
  [ ! -f "$work/license.bak" ] || { cp "$work/license.bak" "$(license_file)"; rm -f "$work/license.bak"; }
  git checkout -q -- . && git clean -fdq && rm -rf app/build/doc app/coverage api/coverage api/tmp
  # A defect that migrates leaves its columns behind: reload both databases from the schema.
  [ "$part" != api ] || (cd api && bin/rails db:schema:load) >"$work/reset.log" 2>&1 || { echo "FAIL reset: could not reload the schema"; cat "$work/reset.log"; exit 1; }
}

# One command per tool, as bin/checks and tool/checks run them (the ones that need the
# network are left out). Each runs in the api/ or app/ directory.
api_tools() {
  cat <<'LIST'
frozen-bundle|BUNDLE_FROZEN=true bundle check
exceptions|bin/check-exceptions
specs|FB_TRACE=trace_only FB_TRACE_FILE=tmp/factory_trace.json bundle exec rspec
rubocop|bin/rubocop
brakeman|bin/brakeman --no-pager -q
reek|bundle exec reek app lib
flog|bundle exec flog -m app lib | awk '/^ *[0-9]+\.[0-9]+: [A-Z][A-Za-z0-9_:]*[#.]/ { if ($1 + 0 > 20) bad = 1 } END { exit bad }'
flay|bundle exec flay app lib | grep -q '= 0$'
rubycritic|bundle exec rubycritic --minimum-score 95 --format console --no-browser app lib
debride|r=$(bundle exec debride --rails --whitelist .debride_whitelist app lib 2>&1) && [ -n "$r" ] && [ "$(grep -v '^NOTE:' <<<"$r" | grep -c '^  ')" = 0 ]
rails-best-practices|bundle exec rails_best_practices .
traceroute|FAIL_ON_ERROR=1 bundle exec rake traceroute
active-record-doctor|RAILS_ENV=test bundle exec rake active_record_doctor
database-consistency|RAILS_ENV=test bundle exec database_consistency
yard|bundle exec yard stats --list-undoc | grep -q '100.00% documented'
openapi-current|cp openapi/v1.yml tmp/v1.yml && MIN_COVERAGE=0 bin/rake rswag:specs:swaggerize >/dev/null && cmp -s openapi/v1.yml tmp/v1.yml
LIST
}
app_tools() {
  cat <<'LIST'
lockfile|flutter pub get --enforce-lockfile
format|dart format --output=none --set-exit-if-changed .
analyze|flutter analyze
dependency-validator|dart run dependency_validator
metrics|dart run dart_code_linter:metrics analyze lib --set-exit-on-violation-level=warning
unused-files|dart run dart_code_linter:metrics check-unused-files lib
unused-code|dart run dart_code_linter:metrics check-unused-code lib
tests|rm -rf coverage && flutter test --coverage
coverage|[ -f coverage/lcov.info ] && awk -F: '/^LF:/ { found += $2 } /^LH:/ { hit += $2 } END { exit (found == 0 || hit < found) }' coverage/lcov.info
licenses|dart pub global run very_good_cli:very_good packages check licenses --dependency-type=direct-main,transitive --allowed=MIT,BSD-2-Clause,BSD-3-Clause,Apache-2.0
dart-doc|docs=$(dart doc --output build/doc --validate-links 2>&1) || { echo "$docs"; exit 1; }; grep -q 'Found 0 warnings and 0 errors' <<<"$docs" || { echo "$docs"; exit 1; }
LIST
}

# Runs every tool on its own and prints the ones that fail (OVERLAP=1).
run_each() { # run_each LABEL
  local caught=() name command
  while IFS='|' read -r name command; do
    [ -n "$name" ] || continue
    (cd "$part" && mkdir -p tmp && bash -c "$command") >"$work/tool-$name.log" 2>&1 || {
      caught+=("$name")
      [ -z "${OVERLAP_LOGS:-}" ] || { echo "     --- $name:"; tail -8 "$work/tool-$name.log" | sed 's/^/     | /'; }
    }
  done < <("${part}_tools")
  echo "     $1: ${caught[*]:-nothing}"
  rows+=("$1 | ${caught[*]:-nothing}")
}

# defect LABEL STEP-PATTERN FUNCTION [raw]: (pattern NONE: the checks are expected to pass, a documented gap)
# FUNCTION applies the defect inside the project.
# In the app, the code is formatted afterwards unless "raw", so that the format step
# does not hide the check that is meant to catch the defect.
defect() {
  local label=$1 expected=$2 apply=$3 step status
  [ -z "${ONLY:-}" ] || [[ $label =~ $ONLY ]] || return 0 # ONLY=regex runs the matching defects
  "$apply" >"$work/apply.log" 2>&1 || { echo "FAIL $label: could not apply the defect"; cat "$work/apply.log"; fail=1; reset; return; }
  [ "$part" = app ] && [ "${4:-}" != raw ] && (cd app && dart format . >/dev/null 2>&1)
  if [ -z "$(git status --porcelain)" ]; then echo "FAIL $label: the defect changed nothing"; fail=1; return; fi
  if [ -n "${OVERLAP:-}" ]; then run_each "$label"; reset; return; fi
  step=$(run_checks); status=$?
  if [ "$status" = 0 ] && [ "$expected" = NONE ]; then
    echo "ok   $label: not caught, as documented (a known gap)"; rows+=("$label | passed (known gap) | -")
  elif [ "$status" = 0 ]; then
    echo "FAIL $label: the checks PASSED with the defect"; fail=1; rows+=("$label | passed | -")
  elif grep -qE "$expected" <<<"$step"; then
    echo "ok   $label: failed in '${step#==> }'"; rows+=("$label | failed | ${step#==> }")
  else
    echo "FAIL $label: failed in '${step#==> }', expected /$expected/"; tail -15 "$work/last.log"; fail=1; rows+=("$label | failed elsewhere | ${step#==> }")
  fi
  reset
}

baseline=$(run_checks); status=$?
if [ "$status" != 0 ]; then echo "FAIL baseline: the generated $part checks fail"; tail -30 "$work/last.log"; exit 1; fi
echo "ok   baseline: the generated $part checks pass"
[ -z "${OVERLAP:-}" ] || run_each "baseline (every tool must pass on the clean project)"

# TIMES=1: wall time of each tool on the clean project, three runs each, then stop.
if [ -n "${TIMES:-}" ]; then
  echo "tool | seconds (3 runs) | median"
  while IFS='|' read -r name command; do
    [ -n "$name" ] || continue
    runs=()
    for _ in 1 2 3; do
      begin=$(date +%s.%N)
      (cd "$part" && mkdir -p tmp && bash -c "$command") >/dev/null 2>&1
      runs+=("$(awk -v b="$begin" -v e="$(date +%s.%N)" 'BEGIN { printf "%.1f", e - b }')")
    done
    echo "$name | ${runs[*]} | $(printf '%s\n' "${runs[@]}" | sort -n | sed -n 2p)"
  done < <("${part}_tools")
  exit 0
fi

# A spec for the code a defect adds, so that the specs themselves still pass.
spec() { # spec NAME RUBY-BODY
  printf 'require "rails_helper"\n\nRSpec.describe Note do\n%s\nend\n' "$2" >"api/spec/models/note_$1_spec.rb"
}

api_gemfile() { echo 'gem "rainbow"' >>api/Gemfile; }
api_expired() { sed -i 's/review-by: .*/review-by: 2020-01-01/' api/config/bundler-audit.yml; }
api_behavior() { sed -i 's/status: :created/status: :ok/' api/app/controllers/notes_controller.rb; }
api_uncovered() { add_to_class api/app/models/note.rb '
  # Not covered by any spec.
  def shout
    title.upcase
  end'; }
api_openapi() { sed -i '0,/title:/s/title: .*/title: edited by hand/' api/openapi/v1.yml; }
api_style() { sed -i 's/validates :title, presence: true/validates( :title , presence: true/; s/maximum: 200 }/maximum: 200 })/' api/app/models/note.rb; }
api_sql() { sed -i "s/Note.order(:id)/Note.where(\"title IS NOT NULL#{params[:q]}\").order(:id)/" api/app/controllers/notes_controller.rb; }
api_params() { add_to_class api/app/models/note.rb '
  # Joins its arguments.
  def self.join(first, second, third, fourth)
    [ first, second, third, fourth ].join
  end'
  spec join '  it "joins" do
    expect(described_class.join(1, 2, 3, 4)).to eq("1234")
  end'; }
api_flog() { add_to_class api/app/models/note.rb '
  # Adds up the lengths of its arguments in many steps.
  def self.total(first, second)
    firsts = [ first, second ].map { |value| value.to_s.length * 2 + value.abs % 3 }.sum
    seconds = [ first, second ].map { |value| value.to_s.length * 3 + value.abs % 5 }.sum
    thirds = [ firsts, seconds ].map { |value| value.to_s.length * 4 + value.abs % 7 }.sum
    [ firsts, seconds, thirds ].map { |value| value.to_s.length * 5 + value.abs % 11 }.sum
  end'
  spec total '  it "adds" do
    expect(described_class.total(1, 2)).to be_positive
  end'; }
api_route() { sed -i 's/only: %i\[index create\]/only: %i[index create show]/' api/config/routes.rb; }
api_unreachable() { add_to_class api/app/controllers/notes_controller.rb '
  # Answers without content; no route leads here.
  def ping = head(:no_content)'; }
api_undoc() { sed -i 's/^class Note < ApplicationRecord$/class Note < ApplicationRecord\n  TITLE_LIMIT = 200/; s/maximum: 200/maximum: TITLE_LIMIT/' api/app/models/note.rb; }
api_dead() { add_to_class api/app/models/note.rb '
  # Nothing in the application calls this.
  def unused_helper
    1
  end'
  spec unused '  it "runs" do
    expect(described_class.new.unused_helper).to eq(1)
  end'; }
# A gem with a published advisory (kramdown 2.2.1, CVE-2021-28834).
api_vulnerable() { (cd api && echo 'gem "kramdown", "2.2.1"' >>Gemfile && bundle install --quiet); }
# A local gem under a license that is not allowed; no download needed.
api_refused_license() {
  mkdir -p api/vendor/refused/lib && : >api/vendor/refused/lib/refused.rb
  printf 'Gem::Specification.new do |s|\n  s.name = "refused"\n  s.version = "1.0.0"\n  s.summary = "x"\n  s.authors = ["x"]\n  s.files = ["lib/refused.rb"]\n  s.license = "GPL-3.0"\nend\n' >api/vendor/refused/refused.gemspec
  (cd api && echo 'gem "refused", path: "vendor/refused"' >>Gemfile && bundle install --quiet)
}
# A reference column with neither index nor foreign key.
api_reference() {
  printf 'class AddOwnerToNotes < ActiveRecord::Migration[8.1]\n  def change\n    add_column :notes, :note_id, :bigint\n  end\nend\n' >"api/db/migrate/$(date -u +%Y%m%d%H%M%S)_add_owner_to_notes.rb"
  (cd api && bin/rails db:migrate && RAILS_ENV=test bin/rails db:schema:load)
}
# A uniqueness validation that no unique index backs.
api_uniqueness() { sed -i 's/validates :title, presence: true, length: { maximum: 200 }/validates :title, presence: true, length: { maximum: 200 }, uniqueness: true/' api/app/models/note.rb; }
api_nplusone() { spec queries '  it "reads one at a time" do
    ids = Array.new(3) { create(:note).id }
    expect(ids.map { |id| described_class.find_by(id: id).id }).to eq(ids)
  end'; }
api_sbom() { printf '\n!/vendor/sbom-defect\n' >>api/.gitignore; sed -i 's|-o tmp/sbom.xml|-o /proc/sbom.xml|' api/bin/checks; }
api_unsafe_migration() {
  printf 'class DropTitle < ActiveRecord::Migration[8.1]\n  def change\n    remove_column :notes, :title, :string\n  end\nend\n' >"api/db/migrate/$(date -u +%Y%m%d%H%M%S)_drop_title.rb"
}
api_smelly() { for n in 1 2 3 4 5 6; do printf 'class Smelly%s\n  def a(x, y, z, w, v)\n    if x then if y then if z then if w then v.a.b.c.d else v.e.f.g end else x.h.i end else y.j.k end else z.l.m end\n    if x then if y then if z then if w then v.a.b.c.d else v.e.f.g end else x.h.i end else y.j.k end else z.l.m end\n  end\nend\n' "$n" >"api/app/models/smelly$n.rb"; done; }

# alone LABEL COMMAND FUNCTION MESSAGE: a tool that another step of bin/checks would hide, or
# that is not a step of it. The command must pass before the defect and fail after,
# with MESSAGE in its output, so that a defect that merely breaks the command does not count.
alone() {
  local label=$1 command=$2 apply=$3 message=$4
  [ -z "${ONLY:-}" ] || [[ $label =~ $ONLY ]] || return 0
  if ! (cd "$part" && mkdir -p tmp && bash -c "$command") >"$work/alone.log" 2>&1; then
    echo "FAIL $label: fails before the defect"; tail -8 "$work/alone.log"; fail=1; reset; return
  fi
  "$apply" >"$work/apply.log" 2>&1 || { echo "FAIL $label: could not apply the defect"; cat "$work/apply.log"; fail=1; reset; return; }
  if (cd "$part" && mkdir -p tmp && bash -c "$command") >"$work/alone.log" 2>&1; then
    echo "FAIL $label: PASSED with the defect"; fail=1; rows+=("$label | passed | alone")
  elif ! grep -qE "$message" "$work/alone.log"; then
    echo "FAIL $label: failed without /$message/"; tail -12 "$work/alone.log"; fail=1; rows+=("$label | failed elsewhere | alone")
  else
    echo "ok   $label: fails on its own"; rows+=("$label | failed | alone: $command")
  fi
  unset GIT_ALLOW_PROTOCOL
  reset
}
outage() { export GIT_ALLOW_PROTOCOL=none; }

# A factory trait that no example uses.
api_factory() { sed -i 's/^\( *\)factory :note.*do$/&\n\1  trait(:unused) { title { "x" } }/' api/spec/factories/notes.rb; }

api_duplicate() { add_to_class api/app/models/note.rb '
  # Trims a title.
  def self.trimmed(text)
    text.to_s.strip.squeeze(" ").downcase.capitalize.tr("_", " ").sub(/\A\s+/, "").sub(/\s+\z/, "")
  end

  # Trims a body.
  def self.cleaned(text)
    text.to_s.strip.squeeze(" ").downcase.capitalize.tr("_", " ").sub(/\A\s+/, "").sub(/\s+\z/, "")
  end'
  spec trims '  it "trims" do
    expect(described_class.trimmed(" A_b ")).to eq(described_class.cleaned(" A_b "))
  end'; }

app_leak() {
  printf "import 'package:flutter_test/flutter_test.dart';\nimport 'package:material_ui/material_ui.dart';\n\nvoid main() {\n  testWidgets('leaks a controller', (tester) async {\n    expect(TextEditingController().text, isEmpty);\n  });\n}\n" >app/test/leak_defect_test.dart
}
# The contract no longer has the field the client's fake answers with.
app_contract() { sed -i '0,/created_at:/s/created_at:/made_at:/' api/openapi/v1.yml; sed -i 's/- created_at$/- made_at/' api/openapi/v1.yml; }
app_property() { sed -i "s/payload: {'title': title}/payload: {'title': title.trim()}/" app/lib/notes_api.dart; }
app_lock() { sed -i 's/^dependencies:/dependencies:\n  confetti: any/' app/pubspec.yaml; }
# `characters` is already locked as a transitive package; only its kind changes.
app_promoted() { sed -i 's/^dependencies:/dependencies:\n  characters: any/' app/pubspec.yaml; }
# Every test but one that asserts nothing about the app is gone: all mutations survive.
app_weak_tests() {
  rm app/test/*_test.dart
  printf "import 'package:flutter_test/flutter_test.dart';\n\nvoid main() => test('nothing', () => expect(1, 1));\n" >app/test/nothing_test.dart
}
app_format() { printf 'void   main( ){}\n' >app/lib/messy.dart; }
app_analyze() { printf '\n/// Unused.\nvoid unusedLocal() {\n  final x = 1;\n}\n' >>app/lib/notes_api.dart; }
app_import() { sed -i "1i import 'package:flutter/foundation.dart';" app/lib/notes_api.dart; }
app_unused_dep() { (cd app && flutter pub add characters >/dev/null); }
app_complex() { { printf '\n/// Many branches.\nint branches(int a) {\n'
  for n in 1 2 3 4 5 6 7 8 9 10 11 12; do printf '  if (a == %s) return %s;\n' "$n" "$n"; done
  printf '  return 0;\n}\n'; } >>app/lib/notes_api.dart; }
app_orphan() { printf '/// Nothing imports this.\nconst unused = 1;\n' >app/lib/orphan.dart; }
app_unused_code() { printf '\n/// Nothing calls this.\nint neverCalled() => 1;\n' >>app/lib/notes_api.dart; }
app_behavior() { sed -i "s/_send('GET', 200)/_send('GET', 201)/" app/lib/notes_api.dart; }
app_golden() { sed -i '0,/EdgeInsets.all([0-9]*)/s//EdgeInsets.all(40)/' app/lib/notes_page.dart; }
app_branch() { sed -i "s|  Future<List<String>> list() async {|  Future<List<String>> list() async {\n    if (baseUrl.scheme == 'ftp') {\n      throw _unexpected('ftp');\n    }|" app/lib/notes_api.dart; }
app_branch_inline() { sed -i "s|  Future<List<String>> list() async {|  Future<List<String>> list() async {\n    if (baseUrl.scheme == 'ftp') throw _unexpected('ftp');|" app/lib/notes_api.dart; }
app_license() { cp "$(license_file)" "$work/license.bak"; echo "All rights reserved. Do not use." >"$(license_file)"; touch app/pubspec.yaml; echo "# touched" >>app/pubspec.yaml; }
app_doclink() { sed -i 's|/// Where the API listens.|/// Where the API listens, see [NoSuchThing].|' app/lib/notes_api.dart; }

if [ "$part" = api ]; then
  defect "Gemfile changed without the lockfile" "Gemfile and Gemfile.lock" api_gemfile
  defect "expired advisory review date" "Advisory exceptions" api_expired
  defect "a behavior change a spec notices" "Specs" api_behavior
  defect "a method no spec runs" "Specs" api_uncovered
  defect "OpenAPI file edited by hand" "openapi/v1.yml is generated" api_openapi
  defect "style violation" "RuboCop" api_style
  defect "SQL injection" "RuboCop|Brakeman" api_sql
  defect "too many parameters" "Reek" api_params
  defect "a long method (flog)" "Reek|Flog|Flay" api_flog
  defect "duplicated code (flay)" "Reek|Flay|Flog|RuboCop" api_duplicate
  defect "a route without an action" "Rails Best Practices|traceroute" api_route
  defect "an action without a route" "Debride|Rails Best Practices|traceroute" api_unreachable
  defect "an undocumented constant" "YARD|Documentation" api_undoc
  defect "dead code" "Debride" api_dead
  defect "a gem with a known advisory" "Ruby advisories" api_vulnerable
  defect "a dependency with a refused license" "Licenses" api_refused_license
  defect "a reference without index or foreign key" "Rails Best Practices|Schema consistency" api_reference
  defect "uniqueness without a unique index" "Schema consistency" api_uniqueness
  defect "an N+1 query" "Specs" api_nplusone
  defect "an SBOM that cannot be written" "SBOM" api_sbom
  alone "a factory trait no example uses (factory_trace)" "FB_TRACE=trace_only FB_TRACE_FILE=tmp/f.json bundle exec rspec >/dev/null && bundle exec factory_trace tmp/f.json" api_factory "unused"
  alone "a changed line without coverage (undercover)" "MIN_COVERAGE=0 bundle exec rspec >/dev/null && bundle exec undercover --git-dir ../.git --no-hint --compare HEAD" api_uncovered "shout"
  alone "a reference without a foreign key (active_record_doctor)" "RAILS_ENV=test bundle exec rake active_record_doctor" api_reference "note_id"
  alone "an unsafe migration (strong_migrations)" "RAILS_ENV=test bin/rails db:schema:load >/dev/null && RAILS_ENV=test bin/rails db:migrate" api_unsafe_migration "Dangerous operation detected"
  alone "a method above flog's limit" "bundle exec flog -m app lib >tmp/flog.txt && awk '/^ *[0-9]+\\.[0-9]+: [A-Z][A-Za-z0-9_:]*[#.]/ { if (\$1 + 0 > 20) { print; bad = 1 } } END { exit bad }' tmp/flog.txt" api_smelly "Smelly"
  alone "a low quality score (rubycritic)" "bundle exec rubycritic --minimum-score 95 --format console --no-browser app lib" api_smelly "below the minimum"
  alone "an action without a route (traceroute)" "FAIL_ON_ERROR=1 bundle exec rake traceroute" api_unreachable "ping"
  # An outage: the advisory database cannot be updated, which must not pass.
  alone "advisories that cannot be updated" 'GIT_ALLOW_PROTOCOL=${GIT_ALLOW_PROTOCOL-https} bin/bundler-audit check --update' outage "failed to update"
fi

if [ "$part" = app ]; then
  defect "pubspec changed without the lockfile" "Dependencies match pubspec.lock" app_lock raw
  defect "a transitive package declared without updating the lock" "Dependencies match pubspec.lock" app_promoted raw
  defect "unformatted code" "Format" app_format raw
  defect "an analyzer finding" "Analyze" app_analyze
  defect "an import rule broken" "Analyze" app_import
  defect "a declared dependency nothing uses" "Dependencies are declared" app_unused_dep
  defect "a function above the complexity limit" "Complexity" app_complex
  defect "an unused file" "Complexity" app_orphan
  defect "unused code" "Complexity" app_unused_code
  defect "a behavior change a test notices" "Tests" app_behavior
  defect "a layout change a golden notices" "Tests" app_golden
  defect "a branch no test runs (statements on their own lines)" "Line coverage|Tests" app_branch
  # Expected to pass: lcov has line data only, so an untaken branch on a covered line is invisible.
  defect "a branch no test runs (one line)" "NONE" app_branch_inline
  defect "a package with an unrecognized license" "Licenses" app_license
  defect "a broken documentation link" "Documentation|Analyze" app_doclink
  defect "a controller that is never disposed (leak tracking)" "Tests" app_leak
  defect "a contract the client's tests no longer match" "Tests" app_contract
  defect "titles changed before sending (property)" "Tests" app_property
  alone "tests too weak for the mutation score" "dart run mutation_test mutation-test.xml" app_weak_tests "FAILED"
fi

echo
if [ -n "${OVERLAP:-}" ]; then
  printf '%s\n' "defect | tools that fail on it" "${rows[@]}"
  exit 0
fi
printf '%s\n' "defect | result | step" "${rows[@]}"
[ "$fail" = 0 ] && echo "all $part defects were caught"
exit "$fail"
