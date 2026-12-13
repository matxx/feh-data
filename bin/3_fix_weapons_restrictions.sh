#!/usr/bin/env ruby

# Fills missing weapon restrictions ("weapons": null) in data/skills.json from the skill's
# canUseWeapon on the FEH wiki, then commits and pushes the changes.
# Fails without changing anything, listing the problematic skills, when a skill can't be fixed
# automatically.
# Same logic as the Claude skill .claude/skills/fix-weapon-restrictions.

require 'cgi'
require 'json'
require 'net/http'
require 'uri'

FILE = 'data/skills.json'
API = 'https://feheroes.fandom.com/api.php'
# canUseWeapon => [restrictions.weapons, label in the commit message]
MAPPING = {
  '{{WeaponList|All}}' => [{ 'none' => true }, 'no restrictions'],
  '{{WeaponList|exclude=Staff}}' => [{ 'can_not_use' => ['Colorless Staff'] }, 'non staff unit'],
}.freeze

def run!(*cmd)
  system(*cmd, exception: true)
end

# returns [page_title, canUseWeapon] ; canUseWeapon is nil when the page does not exist
def fetch_can_use_weapon(title)
  uri = URI(API)
  uri.query = URI.encode_www_form(
    action: 'query', prop: 'revisions', rvprop: 'content', rvslots: 'main',
    format: 'json', formatversion: 2, redirects: 1, titles: title,
  )
  res = Net::HTTP.get_response(uri, { 'User-Agent' => 'feh-data-bot' })
  raise "wiki API error for #{title}: #{res.code} #{res.body}" unless res.is_a?(Net::HTTPSuccess)

  page = JSON.parse(res.body).dig('query', 'pages', 0)
  return [title, nil] unless page['revisions']

  text = page['revisions'][0].dig('slots', 'main', 'content')
  line = text.each_line.map { |l| l.strip.delete_prefix('|').strip }.find { |l| l.start_with?('canUseWeapon=') }
  [page['title'], line ? line.split('=', 2)[1].strip : '']
end

skills = JSON.parse(File.read(FILE))
targets = skills.select { |s| s['restrictions'].is_a?(Hash) && s['restrictions'].key?('weapons') && s['restrictions']['weapons'].nil? }
puts "#{targets.size} skill(s) with \"weapons\": null"

cache = {}
fixed = []
errors = []
targets.each do |skill|
  # the wiki page is the skill's fandom_id (all ranks of a skill share one page), not its name
  title = CGI.unescape(skill['fandom_id'] || skill['name'])
  page_title, value = cache[title] ||= fetch_can_use_weapon(title)
  restriction, label = MAPPING[value]
  line = "#{skill['id']} | #{skill['name']} | wiki: #{page_title} | canUseWeapon: #{value.inspect}"

  if restriction
    fixed << [skill, restriction, label]
    puts "#{line} -> #{restriction.to_json}"
  else
    reason = value.nil? ? 'wiki page not found' : 'unknown canUseWeapon'
    errors << "#{line} -> #{reason}"
  end
end

empty = skills.select { |s| s.dig('restrictions', 'weapons', 'can_use') == [] }
empty.each do |skill|
  errors << "#{skill['id']} | #{skill['name']} | \"can_use\": [] -> empty weapon restriction"
end

if errors.any?
  puts
  puts "#{errors.size} skill(s) to fix manually (nothing was changed):"
  puts errors
  exit 1
end

exit if fixed.empty?

fixed.each { |skill, restriction, _| skill['restrictions']['weapons'] = restriction }
File.write(FILE, "#{JSON.pretty_generate(skills)}\n")

message = ['fix: add missing weapon restrictions', '']
message += fixed.map { |skill, _, label| "- #{skill['name']} : #{label}" }
run!('git', 'add', FILE)
run!('git', 'commit', '-m', message.join("\n"))
run!('git', 'push', 'origin', 'HEAD:main')
puts "#{fixed.size} skill(s) fixed, committed and pushed"
