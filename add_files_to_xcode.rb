#!/usr/bin/env ruby

# Automated script to add new Swift files to Xcode project
# This avoids manual steps and potential errors

require 'xcodeproj'

PROJECT_PATH = 'NewtonWallet.xcodeproj'
FILES_TO_ADD = [
  'Newton/NewtonCore/UTXO.swift',
  'Newton/NewtonCore/DNSSeeds.swift',
  'Newton/NewtonCore/Script.swift',
  'Newton/NewtonCore/SegWit.swift',
  'Newton/NewtonCore/Bech32.swift'
]

puts "🔧 Adding files to Xcode project..."
puts ""

# Check if xcodeproj gem is installed
begin
  require 'xcodeproj'
rescue LoadError
  puts "❌ xcodeproj gem not found. Installing..."
  system('gem install xcodeproj')
  require 'xcodeproj'
end

# Open project
project = Xcodeproj::Project.open(PROJECT_PATH)

# Find the NewtonCore group
newton_core_group = project.main_group.find_subpath('Newton/NewtonCore', true)

if newton_core_group.nil?
  puts "❌ Could not find Newton/NewtonCore group in project"
  exit 1
end

# Find the main target
target = project.targets.first

# Add each file
FILES_TO_ADD.each do |file_path|
  # Check if file exists
  unless File.exist?(file_path)
    puts "❌ File not found: #{file_path}"
    next
  end

  # Get just the filename
  filename = File.basename(file_path)

  # Check if already added
  existing_file = newton_core_group.files.find { |f| f.path == filename }
  if existing_file
    puts "⚠️  #{filename} already in project, skipping..."
    next
  end

  # Add file reference
  file_ref = newton_core_group.new_reference(file_path)

  # Add to build phase (compile sources)
  target.add_file_references([file_ref])

  puts "✅ Added #{filename}"
end

# Save project
project.save

puts ""
puts "✅ All files added successfully!"
puts "🚀 Now run: xcodebuild -project NewtonWallet.xcodeproj -scheme NewtonWallet build"
puts ""
