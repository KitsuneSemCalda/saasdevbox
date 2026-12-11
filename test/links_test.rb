#!/usr/bin/env ruby
# frozen_string_literal: true

# Every relative link in the repository's Markdown files reaches a file that
# exists, and every #anchor names a heading of its target, as GitHub makes them.
# External links are not fetched.
#
#   ruby test/links_test.rb
require "set"

Dir.chdir(File.expand_path("..", __dir__))

# GitHub's anchor: lower case, punctuation other than - and _ dropped, spaces to -.
def anchor(heading) = heading.delete("`").downcase.strip.gsub(/[^\p{Alnum} _-]/, "").tr(" ", "-")

files = IO.popen(%w[git ls-files -z *.md], &:read).split("\0")
anchors = files.to_h do |file|
  text = File.read(file).gsub(/^```.*?^```/m, "")
  [file, text.scan(/^\#{1,6}\s+(.+?)\s*#*$/).flatten.map { |heading| anchor(heading) }.to_set]
end

broken = files.flat_map do |file|
  File.read(file).gsub(/^```.*?^```/m, "").scan(/\]\(([^)\s]+)\)/).flatten.filter_map do |link|
    next if link.match?(/\A[a-z][a-z0-9+.-]*:/i)

    path, fragment = link.split("#", 2)
    target = path.empty? ? file : File.expand_path(path, File.dirname(file)).delete_prefix("#{Dir.pwd}/")
    if !path.empty? && !File.exist?(target)
      "#{file}: no file #{link}"
    elsif fragment && anchors.key?(target) && !anchors[target].include?(fragment)
      "#{file}: no heading #{link}"
    end
  end
end

puts broken
puts "#{files.size} files checked, #{broken.size} broken link(s)."
exit(broken.empty? ? 0 : 1)
