#!/usr/bin/env ruby

# Commits the changes of data/ and scraped/, and pushes them. The scope tells where they come from:
#   chore(ingame): v1100d_newyear data update (matxx/feh-assets-json@66056b8)
#   chore(feh-data-builder): export the maps of the game (matxx/feh-data-builder@959ddc0)
#   chore(daily-scrape): 2026-12-29 update
#   chore(manual-scrape): 2026-12-29 update

require 'date'

FOLDERS = %w[data scraped].freeze
PUSH_ATTEMPTS = 5

def run!(*cmd)
  system(*cmd, exception: true)
end

# subject of the commit that triggered the workflow, without its type: "feat(maps): the subject" => "the subject"
# (a merged pull request has its title after the subject)
def description(message)
  subject, *others = message.lines.map(&:strip).reject(&:empty?)
  subject = others.first || subject if subject&.start_with?('Merge pull request')
  subject&.sub(/\A[a-z]+(\([^)]*\))?!?: */i, '')
end

if `git status --porcelain -- #{FOLDERS.join(' ')}`.strip.empty?
  puts 'no changes in data/ and scraped/, nothing to commit'
  exit
end

scope = ENV['COMMIT_SCOPE'].to_s.empty? ? 'manual-scrape' : ENV['COMMIT_SCOPE']
subject = description(ENV['COMMIT_MESSAGE'].to_s) || "#{Date.today.iso8601} update"

# the repo and commit that triggered the workflow: 'feh-assets-json-updated' and its sha
# => "(matxx/feh-assets-json@1234567)", a link on GitHub
repo = ENV['DISPATCH_EVENT'].to_s[/\A(.+)-updated\z/, 1]
if repo
  commit = ["matxx/#{repo}", ENV['DISPATCH_SHA'].to_s[0, 7]].reject(&:empty?).join('@')
  subject = "#{subject} (#{commit})"
end

run!('git', 'add', *FOLDERS)
run!('git', 'commit', '-m', "chore(#{scope}): #{subject}")

# the other workflow may have pushed in the meantime. They do not write in the same folder: no conflict.
attempt = 1
until system('git', 'push', 'origin', 'HEAD:main')
  abort "not pushed after #{attempt} attempts" if attempt == PUSH_ATTEMPTS

  attempt += 1
  run!('git', 'pull', '--rebase', 'origin', 'main')
end
