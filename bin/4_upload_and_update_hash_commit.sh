#!/usr/bin/env ruby

hash = `git rev-parse HEAD`.strip

# upload files to s3

require 'aws-sdk-s3'
require 'dotenv'
require 'json'

Dotenv.load(File.expand_path('../.env', __dir__))

Aws.config[:region] = ENV.fetch('S3_REGION')
Aws.config[:credentials] = Aws::Credentials.new(
  ENV.fetch('S3_ACCESS_KEY_ID'),
  ENV.fetch('S3_SECRET_ACCESS_KEY'),
)

bucket_name = ENV.fetch('S3_BUCKET_NAME')
tm = Aws::S3::TransferManager.new
Dir['data/*.json'].each do |filename|
  key = "commits/#{hash}/#{filename.gsub(%r{\Adata/}, '')}"
  tm.upload_stream(bucket: bucket_name, key:, content_type: 'application/json') do |write_stream|
    write_stream << JSON.dump(JSON.parse(File.read(filename)))
  end
end

# update local env variables (only exist on a dev machine, not in CI)

def replace_in_file(path, regexp, replacement)
  return unless File.exist?(path)

  content = File.read(path)
  content.sub!(regexp, replacement)
  File.write(path, content)
end

replace_in_file(
  File.expand_path('~/matxx.sh'),
  /^export FEH_PEELER_COMMIT_HASH=.*$/,
  "export FEH_PEELER_COMMIT_HASH=#{hash}",
)
replace_in_file(
  File.expand_path('../feh-peeler/.env'),
  /^NUXT_PUBLIC_COMMIT_HASH=.*$/,
  "NUXT_PUBLIC_COMMIT_HASH=#{hash}",
)

# update cloudflare worker secret

require 'net/http'
require 'uri'

account_id  = ENV.fetch('CLOUDFLARE_ACCOUNT_ID')
api_token   = ENV.fetch('CLOUDFLARE_API_TOKEN')
script_name = 'feh-peeler'

uri = URI("https://api.cloudflare.com/client/v4/accounts/#{account_id}/workers/scripts/#{script_name}/secrets")

req = Net::HTTP::Put.new(uri, {
  'Authorization' => "Bearer #{api_token}",
  'Content-Type' => 'application/json',
})
req.body = { name: 'NUXT_PUBLIC_COMMIT_HASH', text: hash, type: 'secret_text' }.to_json

res = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(req) }
raise "Cloudflare API error: #{res.code} #{res.body}" unless res.is_a?(Net::HTTPSuccess)

puts hash
