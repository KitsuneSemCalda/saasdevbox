#!/usr/bin/env ruby
# frozen_string_literal: true

# Reads a Grype JSON report of the box image and decides.
#
#   image_scan_check.rb REPORT.json EXCEPTIONS
#
# Blocks (exit 1): an Arch package (alpm) with a fix available, unless an exception
# names its id with an expiry date that has not passed. Everything else is reported
# and does not block: a finding with no fix cannot be acted on by rebuilding, and the
# "binary" matches come from guessing a package from a file name.
# Fails closed (exit 2): a report that cannot be read, one that does not recognize the
# distribution (the scanner then read no Arch packages and "no findings" means nothing),
# or an exception line without a valid date.
require "date"
require "json"

def stop(code, message)
  warn message
  exit code
end

report_path, exceptions_path = ARGV
stop(2, "usage: image_scan_check.rb REPORT.json EXCEPTIONS") unless report_path && exceptions_path

report = begin
  JSON.parse(File.read(report_path))
rescue SystemCallError, JSON::ParserError => e
  stop(2, "cannot read the report: #{e.message}")
end
distro = report.dig("distro", "name")
stop(2, "the scanner did not recognize the distribution (got #{distro.inspect}); it read no Arch packages") unless distro == "archlinux"

# One exception per line: ID, a reason, and the expiry date (YYYY-MM-DD) last.
exceptions = {}
File.readlines(exceptions_path, chomp: true).each do |line|
  next if line.strip.empty? || line.start_with?("#")

  id, *rest = line.split
  date = rest.last.to_s
  stop(2, "exception #{id}: the last word must be an expiry date (YYYY-MM-DD)") unless date.match?(/\A\d{4}-\d{2}-\d{2}\z/)
  exceptions[id] = Date.strptime(date, "%Y-%m-%d")
rescue Date::Error
  stop(2, "exception #{id}: #{date} is not a date")
end

blocking = []
other = 0
report.fetch("matches", []).each do |m|
  id = m.dig("vulnerability", "id")
  fixable = m.dig("artifact", "type") == "alpm" && m.dig("vulnerability", "fix", "state") == "fixed"
  if !fixable
    other += 1
  elsif exceptions.key?(id) && exceptions[id] >= Date.today
    other += 1
  else
    why = exceptions.key?(id) ? " (exception expired #{exceptions[id]})" : ""
    blocking << "#{id} #{m.dig('artifact', 'name')} #{m.dig('artifact', 'version')}, fixed in #{m.dig('vulnerability', 'fix', 'versions').join(', ')}#{why}"
  end
end

puts "#{blocking.size} blocking, #{other} not blocking"
blocking.each { |line| puts "  blocking: #{line}" }
exit(blocking.empty? ? 0 : 1)
