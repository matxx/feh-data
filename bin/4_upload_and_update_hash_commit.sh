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

# point feh-peeler to this commit: it reads the hash from commits/latest.json (cached 5 minutes)
# uploaded last, once every file of the commit is available

s3 = Aws::S3::Client.new
s3.put_object(
  bucket: bucket_name,
  key: 'commits/latest.json',
  body: JSON.dump({ commit_hash: hash }),
  content_type: 'application/json',
  cache_control: 'max-age=300',
)

# update local env variables (only exist on a dev machine, not in CI)

def set_env_var(path, name, value)
  return unless File.exist?(path)

  content = File.read(path)
  line = "#{name}=#{value}"
  if content.match?(/^#{name}=/)
    content.sub!(/^#{name}=.*$/, line)
  else
    content << "\n" unless content.empty? || content.end_with?("\n")
    content << "#{line}\n"
  end
  File.write(path, content)
end

set_env_var(File.expand_path('../../feh-peeler/.env', __dir__), 'NUXT_PUBLIC_COMMIT_HASH', hash)
set_env_var(File.expand_path('../../feh-scrapper/.env', __dir__), 'COMMIT_HASH', hash)

puts hash
