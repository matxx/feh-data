#!/usr/bin/env ruby

require 'date'

FOLDERS = %w[data scraped].freeze

def run!(*cmd)
  system(*cmd, exception: true)
end

if `git status --porcelain -- #{FOLDERS.join(' ')}`.strip.empty?
  puts 'no changes in data/ and scraped/, nothing to commit'
  exit
end

# message of the commit that triggered the workflow, if any
message = ENV['COMMIT_MESSAGE'].to_s.strip
message = "chore: #{Date.today.strftime('%Y-%m-%d')} update" if message.empty?

# the repo and commit that triggered the workflow, at the end of the subject:
# 'feh-assets-json-updated' and its sha => "feat: the subject (matxx/feh-assets-json@1234567)", a link on GitHub
repo = ENV['DISPATCH_EVENT'].to_s[/\A(.+)-updated\z/, 1]
if repo
  commit = ["matxx/#{repo}", ENV['DISPATCH_SHA'].to_s[0, 7]].reject(&:empty?).join('@')
  message = message.sub(/$/, " (#{commit})")
end

run!('git', 'add', *FOLDERS)
run!('git', 'commit', '-m', message)
run!('git', 'push', 'origin', 'HEAD:main')
