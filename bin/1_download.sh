#!/usr/bin/env ruby

require 'aws-sdk-s3'
require 'dotenv'

# the files made from the websites, the other ones go in data/
SCRAPED = %w[
  accents.json
  banners.json
  skills-availabilities.json
  skills-extras.json
  skills-links.json
  skills-ratings-game8.json
  units-availabilities.json
  units-extras.json
  units-heroic_grails.json
  units-links.json
  units-ratings-game8.json
].freeze

Dotenv.load(File.expand_path('../.env', __dir__))

# get the latest commits first, so that bin/2_commit.sh can push without conflicts
system('git', 'pull', '--ff-only', 'origin', 'main', exception: true)

Aws.config[:region] = ENV.fetch('S3_REGION')
Aws.config[:credentials] = Aws::Credentials.new(
  ENV.fetch('S3_ACCESS_KEY_ID'),
  ENV.fetch('S3_SECRET_ACCESS_KEY'),
)

tm = Aws::S3::TransferManager.new
bucket_name = ENV.fetch('S3_BUCKET_NAME')
bucket = Aws::S3::Bucket.new(bucket_name)
bucket.objects(prefix: 'exports').each do |obj|
  next if obj.key.include?('errors')

  filename = File.basename(obj.key)
  folder = SCRAPED.include?(filename) ? 'scraped' : 'data'
  tm.download_file("#{folder}/#{filename}", bucket: bucket_name, key: obj.key)
end
