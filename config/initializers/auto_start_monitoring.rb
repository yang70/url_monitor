# Auto-start monitoring for all active URLs when Rails starts
# This ensures monitoring resumes after server restarts

Rails.application.config.after_initialize do
  # Only run this in non-test environments and when the database is available
  next if Rails.env.test?

  begin
    # Check if the database and tables exist
    if ActiveRecord::Base.connection.table_exists?('monitored_urls')
      active_urls = MonitoredUrl.active

      if active_urls.any?
        Rails.logger.info "🚀 Auto-starting monitoring for #{active_urls.count} active URL(s)..."

        # Clear any stuck or duplicate jobs first
        stuck_jobs = SolidQueue::Job.where(
          class_name: 'UrlMonitoringJob',
          finished_at: nil
        )

        if stuck_jobs.any?
          Rails.logger.info "🧹 Clearing #{stuck_jobs.count} existing monitoring jobs..."
          stuck_jobs.delete_all
        end

        # Start fresh jobs for all active URLs
        active_urls.each do |url|
          UrlMonitoringJob.perform_later(url.id)
          Rails.logger.info "   ✅ Started monitoring: #{url.description} (every #{url.frequency_minutes} min)"
        end

        Rails.logger.info "🎯 All active URL monitoring jobs scheduled successfully!"
      else
        Rails.logger.info "📭 No active URLs found to monitor"
      end
    end
  rescue ActiveRecord::StatementInvalid, ActiveRecord::NoDatabaseError => e
    # Database might not be set up yet (during migrations, etc.)
    Rails.logger.info "⏳ Database not ready for auto-start monitoring: #{e.message}"
  rescue StandardError => e
    Rails.logger.error "❌ Failed to auto-start monitoring: #{e.message}"
  end
end
