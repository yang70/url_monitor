class MonitoredUrl < ApplicationRecord
  validates :url, presence: true, format: { with: URI::DEFAULT_PARSER.make_regexp }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :description, presence: true
  validates :frequency_minutes, presence: true, numericality: {
    greater_than: 0,
    less_than_or_equal_to: 10080 # 1 week in minutes
  }

  before_save :generate_content_hash, if: :url_changed?
  after_create :analyze_content_structure

  # Scopes
  scope :active, -> { where(active: true) }
  scope :inactive, -> { where(active: false) }

  # Frequency options for the UI
  FREQUENCY_OPTIONS = [
    ['Every 5 minutes', 5],
    ['Every 15 minutes', 15],
    ['Every 30 minutes', 30],
    ['Every hour', 60],
    ['Every 2 hours', 120],
    ['Every 6 hours', 360],
    ['Every 12 hours', 720],
    ['Every day', 1440],
    ['Every 2 days', 2880],
    ['Every week', 10080]
  ].freeze

  def fetch_content
    response = HTTParty.get(url, follow_redirects: true, timeout: 10)
    response.body if response.success?
  rescue StandardError => e
    Rails.logger.error "Failed to fetch content from #{url}: #{e.message}"
    nil
  end

  def content_changed?
    current_content = fetch_content
    return false unless current_content

    # If we have a content selector, only monitor that specific section
    if content_selector.present?
      targeted_content = extract_targeted_content(current_content)
      return false unless targeted_content

      current_hash = Digest::SHA256.hexdigest(targeted_content)
    else
      # Fall back to monitoring entire page
      current_hash = Digest::SHA256.hexdigest(current_content)
    end

    current_hash != content_hash
  end

  def update_content_hash!
    current_content = fetch_content
    if current_content
      # Use targeted content if selector is available
      if content_selector.present?
        targeted_content = extract_targeted_content(current_content)
        content_to_hash = targeted_content || current_content
      else
        content_to_hash = current_content
      end

      self.content_hash = Digest::SHA256.hexdigest(content_to_hash)
      self.last_checked = Time.current
      save!
    end
  end

  def frequency_in_words
    case frequency_minutes
    when 1...60
      "#{frequency_minutes} minute#{'s' if frequency_minutes != 1}"
    when 60...1440
      hours = frequency_minutes / 60
      "#{hours} hour#{'s' if hours != 1}"
    when 1440...10080
      days = frequency_minutes / 1440
      "#{days} day#{'s' if days != 1}"
    when 10080
      "1 week"
    else
      "#{frequency_minutes} minutes"
    end
  end

  def next_check_time
    return nil unless last_checked
    last_checked + frequency_minutes.minutes
  end

  def ready_for_check?
    return false unless active?
    return true unless last_checked
    Time.current >= next_check_time
  end

  def stop_monitoring!
    update!(active: false)
    Rails.logger.info "Stopped monitoring: #{description} (#{url})"
  end

  def start_monitoring!
    update!(active: true)

    # Check if there's already a scheduled job for this URL
    existing_jobs = SolidQueue::Job.where(
      class_name: 'UrlMonitoringJob',
      finished_at: nil
    ).where("arguments LIKE ?", "%#{id}%")

    if existing_jobs.empty?
      # Start the monitoring job
      UrlMonitoringJob.perform_later(id)
      Rails.logger.info "Started monitoring: #{description} (#{url})"
    else
      Rails.logger.info "Monitoring already active: #{description} (#{url})"
    end
  end

  def status_label
    active? ? 'Active' : 'Stopped'
  end

  def status_badge_class
    active? ? 'bg-success' : 'bg-secondary'
  end

  # Extract content from the targeted section using the selector
  def extract_targeted_content(html_content)
    return nil unless content_selector.present?

    # Parse HTML and extract content based on selector
    require 'nokogiri'
    doc = Nokogiri::HTML(html_content)

    # Support different selector types
    case content_selector_type
    when 'css'
      elements = doc.css(content_selector)
    when 'xpath'
      elements = doc.xpath(content_selector)
    when 'id'
      elements = doc.css("##{content_selector}")
    when 'class'
      elements = doc.css(".#{content_selector}")
    else
      # Default to CSS selector
      elements = doc.css(content_selector)
    end

    elements.map(&:to_s).join("\n") if elements.any?
  rescue StandardError => e
    Rails.logger.error "Failed to extract targeted content: #{e.message}"
    nil
  end

  private

  def generate_content_hash
    content = fetch_content
    if content
      # Use targeted content if selector is available
      if content_selector.present?
        targeted_content = extract_targeted_content(content)
        content_to_hash = targeted_content || content
      else
        content_to_hash = content
      end

      self.content_hash = Digest::SHA256.hexdigest(content_to_hash)
      self.last_checked = Time.current
    end
  end

  def analyze_content_structure
    return unless url.present?

    Rails.logger.info "Analyzing content structure for: #{description}"

    # Fetch the current content
    content = fetch_content
    return unless content

    # Ask ChatGPT to analyze the structure and identify where the schedule should appear
    analysis = analyze_structure_with_chatgpt(content)

    if analysis
      self.initial_analysis = analysis[:analysis]
      self.content_selector = analysis[:selector]
      self.content_selector_type = analysis[:selector_type]
      save!

      Rails.logger.info "Content structure analyzed for #{description}: #{content_selector}"
    else
      Rails.logger.warn "Failed to analyze content structure for: #{description}"
    end
  end

  def analyze_structure_with_chatgpt(html_content)
    return nil unless openai_client

    # Truncate content to avoid token limits
    content_preview = html_content.strip.truncate(8000)

    prompt = build_structure_analysis_prompt(content_preview)

    response = openai_client.chat(
      parameters: {
        model: "gpt-4",
        messages: [
          { role: "system", content: "You are an expert at analyzing HTML structure to identify where dynamic content like schedules should appear. Respond with valid JSON only." },
          { role: "user", content: prompt }
        ],
        max_tokens: 800,
        temperature: 0.1
      }
    )

    response_text = response.dig("choices", 0, "message", "content")
    return nil unless response_text

    # Parse the JSON response
    parsed_response = JSON.parse(response_text)
    {
      analysis: parsed_response["analysis"],
      selector: parsed_response["selector"],
      selector_type: parsed_response["selector_type"] || "css"
    }
  rescue StandardError => e
    Rails.logger.error "ChatGPT structure analysis failed: #{e.message}"
    nil
  end

  def build_structure_analysis_prompt(html_content)
    <<~PROMPT
      I'm monitoring this webpage for baseball tournament schedule updates. The page currently may or may not have the schedule posted yet.

      Here's the HTML content:
      #{html_content}

      Please analyze this HTML and identify:
      1. Where a tournament schedule would likely appear when it's published
      2. The best CSS selector, XPath, ID, or class to monitor just that section
      3. A brief analysis of the page structure

      Respond with ONLY valid JSON in this format:
      {
        "analysis": "Brief description of where you think the schedule will appear and why",
        "selector": "The CSS selector, XPath, ID, or class name to monitor",
        "selector_type": "css|xpath|id|class"
      }

      Examples:
      - If you find a div with id="schedule": {"selector": "schedule", "selector_type": "id"}
      - If you find a CSS class: {"selector": "tournament-schedule", "selector_type": "class"}
      - If you need CSS selector: {"selector": "div.main-content .schedule-container", "selector_type": "css"}
      - If you need XPath: {"selector": "//div[@class='schedule']", "selector_type": "xpath"}

      Focus on finding the most specific selector that would contain the schedule information.
    PROMPT
  end

  def openai_client
    @openai_client ||= begin
      api_key = Rails.application.credentials.openai_api_key || ENV['OPENAI_API_KEY']
      OpenAI::Client.new(access_token: api_key) if api_key.present?
    end
  end
end
