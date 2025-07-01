# Create sample monitored URLs for demonstration
puts "Creating sample monitored URLs..."

# Only create if no URLs exist
if MonitoredUrl.count == 0
  sample_urls = [
    {
      url: "https://github.com/rails/rails/releases",
      description: "Rails Framework Releases",
      email: "developer@example.com",
      frequency_minutes: 120  # Every 2 hours
    },
    {
      url: "https://rubyonrails.org/",
      description: "Ruby on Rails Homepage",
      email: "developer@example.com",
      frequency_minutes: 360  # Every 6 hours
    },
    {
      url: "https://openai.com/blog",
      description: "OpenAI Blog",
      email: "ai-enthusiast@example.com",
      frequency_minutes: 1440  # Daily
    }
  ]

  sample_urls.each do |url_data|
    monitored_url = MonitoredUrl.create!(url_data)
    puts "Created: #{monitored_url.description} (checks every #{monitored_url.frequency_in_words})"

    # Start monitoring job for each URL
    UrlMonitoringJob.perform_later(monitored_url.id)
  end

  puts "Sample data created successfully!"
  puts "\nNOTE: These are example URLs with sample email addresses."
  puts "Update the email addresses to receive actual notifications."
else
  puts "Sample data already exists. Skipping seed creation."
end
