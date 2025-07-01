namespace :url_monitor do
  desc "Check all monitored URLs for changes"
  task check_all: :environment do
    include ActionView::Helpers::DateHelper

    puts "Checking all active monitored URLs for changes..."

    active_urls = MonitoredUrl.active
    if active_urls.any?
      active_urls.find_each do |monitored_url|
        puts "Checking: #{monitored_url.description} (#{monitored_url.url})"

        begin
          UrlMonitoringJob.perform_now(monitored_url.id)
          puts "✅ Check completed for #{monitored_url.description}"
        rescue => e
          puts "❌ Error checking #{monitored_url.description}: #{e.message}"
        end
      end
    else
      puts "No active URLs to check."
    end

    puts "Finished checking all active URLs."
  end

  desc "Check a specific URL by ID"
  task :check_url, [:id] => :environment do |t, args|
    id = args[:id]
    unless id
      puts "Usage: rails url_monitor:check_url[ID]"
      exit
    end

    monitored_url = MonitoredUrl.find_by(id: id)
    unless monitored_url
      puts "URL with ID #{id} not found."
      exit
    end

    puts "Checking: #{monitored_url.description} (#{monitored_url.url})"

    begin
      UrlMonitoringJob.perform_now(monitored_url.id)
      puts "✅ Check completed for #{monitored_url.description}"
    rescue => e
      puts "❌ Error: #{e.message}"
    end
  end

  desc "Start monitoring all active URLs (useful after server restart)"
  task start_monitoring: :environment do
    puts "Starting monitoring for all active URLs..."
    puts "========================================="

    active_urls = MonitoredUrl.active

    if active_urls.any?
      active_urls.each do |url|
        begin
          # Schedule the monitoring job
          UrlMonitoringJob.perform_later(url.id)
          puts "✅ Started monitoring: #{url.description} (every #{url.frequency_minutes} min)"
        rescue => e
          puts "❌ Failed to start monitoring for #{url.description}: #{e.message}"
        end
      end

      puts
      puts "🎯 Monitoring started for #{active_urls.count} URL(s)"
      puts "Jobs are now scheduled and will run at their specified frequencies."
    else
      puts "📭 No active URLs found to monitor"
    end
  end

  desc "Show monitoring status"
  task status: :environment do
    include ActionView::Helpers::DateHelper

    puts "URL Monitor Status"
    puts "===================="
    puts "Total URLs: #{MonitoredUrl.count} (Active: #{MonitoredUrl.active.count}, Inactive: #{MonitoredUrl.inactive.count})"
    puts

    MonitoredUrl.find_each do |url|
      puts "#{url.id}: #{url.description}"
      puts "   URL: #{url.url}"
      puts "   Email: #{url.email}"
      puts "   Frequency: Every #{url.frequency_in_words}"
      puts "   Status: #{url.active? ? '✅ Active' : '⏸️ Stopped'}"
      if url.active? && url.last_checked
        puts "   Last checked: #{url.last_checked.strftime('%Y-%m-%d %H:%M:%S')} (#{time_ago_in_words(url.last_checked)} ago)"
        if url.next_check_time
          puts "   Next check: #{url.next_check_time.strftime('%Y-%m-%d %H:%M:%S')} (#{time_ago_in_words(url.next_check_time)} from now)"
        end
      elsif url.active?
        puts "   Status: ⏳ Starting up"
      else
        puts "   Last active: #{url.last_checked ? time_ago_in_words(url.last_checked) + ' ago' : 'Never'}"
      end
      puts
    end
  end

  desc "Check which URLs are ready for monitoring"
  task check_ready: :environment do
    include ActionView::Helpers::DateHelper

    puts "Active URLs Ready for Check"
    puts "============================"

    ready_urls = MonitoredUrl.active.select(&:ready_for_check?)

    if ready_urls.any?
      ready_urls.each do |url|
        puts "#{url.id}: #{url.description}"
        puts "   Frequency: Every #{url.frequency_in_words}"
        if url.last_checked
          puts "   Last checked: #{time_ago_in_words(url.last_checked)} ago"
          puts "   Should have been checked: #{time_ago_in_words(url.next_check_time)} ago"
        else
          puts "   Never checked - ready for initial check"
        end
        puts
      end

      puts "Total ready: #{ready_urls.count}"
    else
      puts "No active URLs are ready for checking at this time."

      puts "\nNext check times for active URLs:"
      MonitoredUrl.active.each do |url|
        next unless url.next_check_time
        puts "#{url.description}: #{time_ago_in_words(url.next_check_time)} from now"
      end
    end
  end

  desc "Test stop/start monitoring functionality"
  task test_stop_start: :environment do
    include ActionView::Helpers::DateHelper

    puts "Testing Stop/Start Monitoring Functionality"
    puts "==========================================="

    # Find a URL to test with
    test_url = MonitoredUrl.active.first

    if test_url
      puts "Testing with URL: #{test_url.description}"
      puts "Current status: #{test_url.status_label}"
      puts

      # Test stopping
      puts "🛑 Stopping monitoring..."
      test_url.stop_monitoring!
      puts "Status after stop: #{test_url.status_label}"
      puts "Active scope count: #{MonitoredUrl.active.count}"
      puts "Inactive scope count: #{MonitoredUrl.inactive.count}"
      puts

      # Test starting
      puts "▶️ Starting monitoring..."
      test_url.start_monitoring!
      puts "Status after start: #{test_url.status_label}"
      puts "Active scope count: #{MonitoredUrl.active.count}"
      puts "Inactive scope count: #{MonitoredUrl.inactive.count}"
      puts

      puts "✅ Test completed successfully!"
    else
      puts "❌ No URLs found to test with."
    end
  end

  desc "Restart monitoring for all active URLs (clears stuck jobs)"
  task restart: :environment do
    puts "🔄 Restarting URL monitoring..."
    puts "=" * 40

    # Clear any existing monitoring jobs
    existing_jobs = SolidQueue::Job.where(
      class_name: 'UrlMonitoringJob',
      finished_at: nil
    )

    if existing_jobs.any?
      puts "🧹 Clearing #{existing_jobs.count} existing jobs..."
      existing_jobs.delete_all
    else
      puts "✨ No existing jobs to clear"
    end

    # Get active URLs
    active_urls = MonitoredUrl.active
    puts "📋 Found #{active_urls.count} active URLs"

    if active_urls.any?
      # Start fresh monitoring jobs
      puts "🚀 Starting fresh monitoring jobs..."
      active_urls.each do |url|
        UrlMonitoringJob.perform_later(url.id)
        puts "   ✅ #{url.description} (every #{url.frequency_minutes} min)"
      end

      # Verify jobs were created
      new_jobs = SolidQueue::Job.where(
        class_name: 'UrlMonitoringJob',
        finished_at: nil
      )
      puts "🎯 #{new_jobs.count} monitoring jobs scheduled"
      puts
      puts "✅ Monitoring restart completed successfully!"
    else
      puts "📭 No active URLs found to monitor"
    end
  end
end
