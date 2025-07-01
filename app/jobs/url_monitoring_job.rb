class UrlMonitoringJob < ApplicationJob
  queue_as :default

  def perform(monitored_url_id)
    puts "***************"
    puts "***************"
    puts "***************"
    puts "***************"
    puts "Performing monitoring job for URL ID: #{monitored_url_id}, Time #{Time.current}"
    puts "***************"
    puts "***************"
    puts "***************"
    puts "***************"
    monitored_url = MonitoredUrl.find_by(id: monitored_url_id)
    return unless monitored_url

    # Skip if monitoring has been stopped
    unless monitored_url.active?
      Rails.logger.info "Monitoring stopped for URL: #{monitored_url.url}"
      return
    end

    Rails.logger.info "Checking URL: #{monitored_url.url}"

    if monitored_url.content_changed?
      puts "***************"
      puts "content changed for URL: #{monitored_url.url}"
      puts "***************"

      Rails.logger.info "Content changed for URL: #{monitored_url.url}"

      # Get the new content and analyze with ChatGPT
      new_content = monitored_url.fetch_content
      old_hash = monitored_url.content_hash

      # Update the stored hash
      monitored_url.update_content_hash!

      # Analyze changes with ChatGPT
      analysis = analyze_changes_with_chatgpt(monitored_url.url, new_content, monitored_url.description)

      # Send email notification
      UrlChangeMailer.content_changed(monitored_url, analysis).deliver_now
    else
      puts "***************"
      puts "content not changed for URL: #{monitored_url.url}"
      puts "***************"
      Rails.logger.info "No changes detected for URL: #{monitored_url.url}"
      monitored_url.update!(last_checked: Time.current)
    end

    # Schedule the next check based on the URL's custom frequency (only if still active)
    if monitored_url.active?
      UrlMonitoringJob.set(wait: monitored_url.frequency_minutes.minutes).perform_later(monitored_url_id)
    else
      Rails.logger.info "Monitoring stopped, not rescheduling: #{monitored_url.url}"
    end
  rescue StandardError => e
    Rails.logger.error "Error monitoring URL #{monitored_url&.url}: #{e.message}"
    # Schedule retry in 5 minutes (only if still active)
    if monitored_url&.active?
      UrlMonitoringJob.set(wait: 5.minutes).perform_later(monitored_url_id)
    end
  end

  private

  def analyze_changes_with_chatgpt(url, content, description)
    return "Content analysis unavailable - OpenAI API key not configured" unless openai_client

    prompt = build_analysis_prompt(url, content, description)

    response = openai_client.chat(
      parameters: {
        model: "gpt-4",
        messages: [
          { role: "system", content: "You are a helpful assistant that analyzes web content changes and provides concise summaries." },
          { role: "user", content: prompt }
        ],
        max_tokens: 500,
        temperature: 0.3
      }
    )

    response.dig("choices", 0, "message", "content") || "Unable to analyze changes"
  rescue StandardError => e
    Rails.logger.error "ChatGPT analysis failed: #{e.message}"
    "Content analysis failed: #{e.message}"
  end

  def build_analysis_prompt(url, content, description)
    content_preview = content&.strip&.truncate(2000) || "No content available"

    <<~PROMPT
      I'm monitoring the URL: #{url}
      Description: #{description}

      The content has changed. Here's the current content (truncated):
      #{content_preview}

      This page will be displaying a baseball team scheduled when it is updated, and I'm monitoring it for changes. Please summarize the scheduled if it is present, and if schedule is not present just say it isn't there yet. Keep your response under 200 words.
    PROMPT
  end

  def openai_client
    @openai_client ||= begin
      api_key = Rails.application.credentials.openai_api_key || ENV['OPENAI_API_KEY']
      OpenAI::Client.new(access_token: api_key) if api_key.present?
    end
  end
end
