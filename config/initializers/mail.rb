# Email configuration for URL Monitor
# Supports Gmail SMTP and other email services

Rails.application.configure do
  # Email delivery settings
  config.action_mailer.perform_deliveries = true
  config.action_mailer.raise_delivery_errors = true

  # Gmail SMTP Configuration
  # To use Gmail, set GMAIL_USERNAME and GMAIL_APP_PASSWORD in your .env file
  if ENV['GMAIL_USERNAME'].present? && ENV['GMAIL_APP_PASSWORD'].present?
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.smtp_settings = {
      address: 'smtp.gmail.com',
      port: 587,
      domain: 'gmail.com',
      user_name: ENV['GMAIL_USERNAME'],
      password: ENV['GMAIL_APP_PASSWORD'],  # Use Gmail App Password (not regular password)
      authentication: 'plain',
      enable_starttls_auto: true
    }
    puts "📧 Gmail SMTP configured for: #{ENV['GMAIL_USERNAME']}"

  # Alternative: SendGrid SMTP
  elsif ENV['SENDGRID_API_KEY'].present?
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.smtp_settings = {
      address: 'smtp.sendgrid.net',
      port: 587,
      domain: 'heroku.com',
      user_name: 'apikey',
      password: ENV['SENDGRID_API_KEY'],
      authentication: 'plain',
      enable_starttls_auto: true
    }
    puts "📧 SendGrid SMTP configured"

  # Alternative: Mailgun SMTP
  elsif ENV['MAILGUN_SMTP_LOGIN'].present? && ENV['MAILGUN_SMTP_PASSWORD'].present?
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.smtp_settings = {
      address: 'smtp.mailgun.org',
      port: 587,
      domain: ENV['MAILGUN_DOMAIN'],
      user_name: ENV['MAILGUN_SMTP_LOGIN'],
      password: ENV['MAILGUN_SMTP_PASSWORD'],
      authentication: 'plain',
      enable_starttls_auto: true
    }
    puts "📧 Mailgun SMTP configured"

  # Development fallback: Save emails to files
  else
    config.action_mailer.delivery_method = :file
    config.action_mailer.file_settings = { location: Rails.root.join('tmp', 'mails') }
    puts "📧 Development mode: Emails saved to tmp/mails/"
  end

  # Default URL for generating links in emails
  config.action_mailer.default_url_options = {
    host: Rails.env.production? ? ENV['APP_HOST'] || 'localhost' : 'localhost',
    port: Rails.env.production? ? nil : 3000
  }
end
