#!/usr/bin/env ruby

hash = `git rev-parse HEAD`.strip

# upload files to s3

require 'aws-sdk-s3'
require 'dotenv'
require 'json'

Dotenv.load(File.expand_path('../.env', __dir__))

# both folders are published in the same one, so that the URLs do not depend on where the files come from
filenames = Dir['{data,scraped}/*.json']
duplicates = filenames.map { |filename| File.basename(filename) }.tally.select { |_, count| count > 1 }.keys
abort "in both data/ and scraped/: #{duplicates.join(', ')}" if duplicates.any?

Aws.config[:region] = ENV.fetch('S3_REGION')
Aws.config[:credentials] = Aws::Credentials.new(
  ENV.fetch('S3_ACCESS_KEY_ID'),
  ENV.fetch('S3_SECRET_ACCESS_KEY'),
)

bucket_name = ENV.fetch('S3_BUCKET_NAME')
# the files of a commit never change: cached one year
COMMIT_CACHE_CONTROL = 'public, max-age=31536000'

tm = Aws::S3::TransferManager.new
filenames.each do |filename|
  key = "commits/#{hash}/#{File.basename(filename)}"
  tm.upload_stream(
    bucket: bucket_name,
    key:,
    content_type: 'application/json',
    cache_control: COMMIT_CACHE_CONTROL,
  ) do |write_stream|
    write_stream << JSON.dump(JSON.parse(File.read(filename)))
  end
end

# point feh-peeler and feh-scraper to this commit: they read the hash from commits/latest.json
# (feh-peeler caches it 5 minutes)
# uploaded last, once every file of the commit is available

s3 = Aws::S3::Client.new

# two workflows publish, Scrape and Build data: do not go back to an older commit when the other one was faster
published =
  begin
    JSON.parse(s3.get_object(bucket: bucket_name, key: 'commits/latest.json').body.read)['commit_hash']
  rescue Aws::S3::Errors::ServiceError => e
    warn "commits/latest.json not read: #{e.message}"
  end
system('git', 'fetch', '--quiet', 'origin', 'main', exception: true)
if published && published != hash && system('git', 'merge-base', '--is-ancestor', hash, published, err: File::NULL)
  puts "#{published} is already published and newer than #{hash}"
  exit
end

s3.put_object(
  bucket: bucket_name,
  key: 'commits/latest.json',
  body: JSON.dump({ commit_hash: hash }),
  content_type: 'application/json',
  cache_control: 'max-age=300',
)

puts hash
