#!/usr/bin/env ruby

require 'date'

def run!(*cmd)
  system(*cmd, exception: true)
end

if `git status --porcelain -- data`.strip.empty?
  puts 'no changes in data/, nothing to commit'
  exit
end

# message of the feh-assets-json commit that triggered the scrap workflow, if any
message = ENV['COMMIT_MESSAGE'].to_s.strip
message = "chore: #{Date.today.strftime('%Y-%m-%d')} update" if message.empty?

run!('git', 'add', 'data')
run!('git', 'commit', '-m', message)
run!('git', 'push', 'origin', 'HEAD:main')
