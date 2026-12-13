#!/usr/bin/env ruby

require 'date'

def run!(*cmd)
  system(*cmd, exception: true)
end

if `git status --porcelain -- data`.strip.empty?
  puts 'no changes in data/, nothing to commit'
  exit
end

run!('git', 'add', 'data')
run!('git', 'commit', '-m', "chore: #{Date.today.strftime('%Y-%m-%d')} update")
run!('git', 'push', 'origin', 'HEAD:main')
