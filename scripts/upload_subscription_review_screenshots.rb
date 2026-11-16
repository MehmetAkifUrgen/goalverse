#!/usr/bin/env ruby
require 'spaceship'
require 'net/http'
require 'json'
require 'digest/md5'

key_id = "3U5GRBXLAR"
issuer_id = "47e0206d-5840-4dbb-b8d7-80f19523322d"
key_filepath = File.expand_path("AuthKey_#{key_id}.p8")
token = Spaceship::ConnectAPI::Token.create(key_id: key_id, issuer_id: issuer_id, filepath: key_filepath)

image_path = "fastlane/metadata/ios/subscription_review.png"
unless File.exist?(image_path)
  puts "ERROR: #{image_path} not found"
  exit 1
end

bytes = File.binread(image_path)
checksum = Digest::MD5.hexdigest(bytes)
filesize = bytes.bytesize

puts "Read image #{image_path}: #{filesize} bytes, MD5: #{checksum}"

subscriptions = [
  { id: "6832933348", name: "Goalverse Pro Monthly" },
  { id: "6832933393", name: "Goalverse Pro Yearly" }
]

def make_req(req, token)
  req["Authorization"] = "Bearer #{token.text}"
  req["Content-Type"] = "application/json"
  Net::HTTP.start(req.uri.hostname, req.uri.port, use_ssl: true) do |http|
    http.request(req)
  end
end

subscriptions.each do |sub|
  sub_id = sub[:id]
  sub_name = sub[:name]
  puts "\n=========================================="
  puts "Processing #{sub_name} (#{sub_id})..."
  puts "=========================================="

  # 1. Check existing review screenshot
  uri = URI("https://api.appstoreconnect.apple.com/v1/subscriptions/#{sub_id}/appStoreReviewScreenshot")
  res = make_req(Net::HTTP::Get.new(uri), token)
  existing_data = JSON.parse(res.body)["data"] rescue nil

  screenshot_id = nil
  upload_ops = nil

  if existing_data && existing_data["id"]
    screenshot_id = existing_data["id"]
    state = existing_data.dig("attributes", "assetDeliveryState", "state")
    puts "Found existing review screenshot #{screenshot_id} (state: #{state})"
    upload_ops = existing_data.dig("attributes", "uploadOperations")

    if state == "COMPLETE"
      puts "Screenshot already COMPLETE for #{sub_name}!"
      next
    end
  else
    puts "No existing screenshot. Creating reservation..."
    create_uri = URI("https://api.appstoreconnect.apple.com/v1/subscriptionAppStoreReviewScreenshots")
    req = Net::HTTP::Post.new(create_uri)
    payload = {
      data: {
        type: "subscriptionAppStoreReviewScreenshots",
        attributes: {
          fileName: "subscription_review.png",
          fileSize: filesize
        },
        relationships: {
          subscription: {
            data: {
              type: "subscriptions",
              id: sub_id
            }
          }
        }
      }
    }
    req.body = JSON.dump(payload)
    res = make_req(req, token)
    if res.code.to_i >= 300
      puts "Error creating reservation: #{res.code} - #{res.body}"
      # If error is that one already exists or in progress, re-fetch
      res_json = JSON.parse(res.body) rescue {}
      next
    end

    created_data = JSON.parse(res.body)["data"]
    screenshot_id = created_data["id"]
    upload_ops = created_data.dig("attributes", "uploadOperations")
    puts "Reservation created: #{screenshot_id}"
  end

  if upload_ops && !upload_ops.empty?
    puts "Uploading #{upload_ops.length} part(s) via Spaceship::ConnectAPI::FileUploader..."
    Spaceship::ConnectAPI::FileUploader.upload(upload_ops, bytes)
    puts "Upload succeeded!"
  else
    puts "No upload operations returned or needed."
  end

  # Commit upload
  puts "Committing screenshot upload for #{screenshot_id}..."
  patch_uri = URI("https://api.appstoreconnect.apple.com/v1/subscriptionAppStoreReviewScreenshots/#{screenshot_id}")
  patch_req = Net::HTTP::Patch.new(patch_uri)
  patch_payload = {
    data: {
      type: "subscriptionAppStoreReviewScreenshots",
      id: screenshot_id,
      attributes: {
        uploaded: true,
        sourceFileChecksum: checksum
      }
    }
  }
  patch_req.body = JSON.dump(patch_payload)
  patch_res = make_req(patch_req, token)
  puts "Commit result: #{patch_res.code}"
  if patch_res.code.to_i < 300
    puts "Screenshot successfully committed!"
  else
    puts "Commit error: #{patch_res.body}"
  end

  # Poll state for up to 30 seconds
  6.times do |i|
    sleep 3
    poll_uri = URI("https://api.appstoreconnect.apple.com/v1/subscriptionAppStoreReviewScreenshots/#{screenshot_id}")
    poll_res = make_req(Net::HTTP::Get.new(poll_uri), token)
    poll_data = JSON.parse(poll_res.body)["data"] rescue {}
    state = poll_data.dig("attributes", "assetDeliveryState", "state")
    puts "Current processing state: #{state} (attempt #{i + 1})"
    break if state == "COMPLETE"
  end
end

puts "\nChecking final subscription states..."
subscriptions.each do |sub|
  sub_id = sub[:id]
  uri = URI("https://api.appstoreconnect.apple.com/v1/subscriptions/#{sub_id}")
  res = make_req(Net::HTTP::Get.new(uri), token)
  data = JSON.parse(res.body)["data"] rescue {}
  name = data.dig("attributes", "name")
  state = data.dig("attributes", "state")
  puts "#{name} (#{sub_id}): state = #{state}"
end

