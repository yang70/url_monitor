# 🔍 URL Monitor

A Ruby on Rails application that monitors URLs for content changes and sends intelligent email notifications powered by OpenAI's ChatGPT API.

## ✨ Features

- **🔍 URL Monitoring**: Automatically checks URLs at custom frequencies (from every 5 minutes to weekly)
- **🤖 AI Analysis**: Uses ChatGPT to analyze and summarize content changes
- **📧 Email Notifications**: Sends detailed email notifications when changes are detected
- **📊 Dashboard**: Beautiful web interface to manage monitored URLs
- **⏸️ Start/Stop Control**: Pause and resume monitoring for individual URLs
- **🔄 Background Jobs**: Efficient background processing with Solid Queue
- **📱 Responsive Design**: Works great on desktop and mobile devices

## 🚀 Quick Start

### Prerequisites

- Ruby 3.2+
- Rails 8.0+
- SQLite3 (included)
- OpenAI API key

### Installation

1. **Clone and setup the project:**
   ```bash
   cd url_monitor
   bundle install
   rails db:create db:migrate
   ```

2. **Configure environment variables:**
   ```bash
   cp .env.example .env
   # Edit .env and add your OpenAI API key
   ```

3. **Seed the database (optional):**
   ```bash
   rails db:seed
   ```

4. **Start the application:**
   ```bash
   rails server
   ```

5. **Start background jobs:**
   ```bash
   # In a separate terminal
   rails solid_queue:start
   ```

6. **Open your browser:**
   ```
   http://localhost:3000
   ```

## ⚙️ Configuration

### OpenAI API Setup

1. Get your API key from [OpenAI Platform](https://platform.openai.com/api-keys)
2. Add it to your `.env` file:
   ```
   OPENAI_API_KEY=your_api_key_here
   ```

### Email Configuration

#### For Development
By default, emails are saved to `tmp/mails/` directory in development mode.

#### For Production with Gmail SMTP (Recommended)
We've made Gmail SMTP configuration simple and secure:

1. **Follow our detailed setup guide:** [GMAIL_SETUP.md](GMAIL_SETUP.md)
2. **Quick setup:**
   ```bash
   # Add to your .env file:
   GMAIL_USERNAME=your.email@gmail.com
   GMAIL_APP_PASSWORD=your_16_character_app_password
   ```

The app will automatically detect and use Gmail SMTP when these variables are set.

#### Alternative Email Services

**SendGrid:**
```ruby
# Add to .env:
SENDGRID_API_KEY=your_sendgrid_api_key
```

**Mailgun:**
```ruby
# Add to .env:
MAILGUN_DOMAIN=your_domain
MAILGUN_SMTP_LOGIN=your_login
MAILGUN_SMTP_PASSWORD=your_password
```

## 📖 Usage

### Adding URLs to Monitor

1. Visit the dashboard at `http://localhost:3000`
2. Click "Add New URL"
3. Fill in:
   - **Description**: A friendly name for the URL
   - **URL**: The complete URL to monitor
   - **Email**: Where to send notifications
   - **Check Frequency**: How often to check (from every 5 minutes to weekly)

### Managing Monitored URLs

- **View Details**: Click on any URL card to see monitoring status
- **Edit**: Update URL settings, email address, frequency, or description
- **Stop Monitoring**: Temporarily pause monitoring without deleting the URL
- **Start Monitoring**: Resume monitoring for a stopped URL
- **Delete**: Permanently remove the URL monitor

Each URL has an **active status** that controls whether monitoring is running:
- **Active**: URL is being checked at the specified frequency
- **Stopped**: Monitoring is paused, no checks or notifications will occur

### Manual Monitoring

Use rake tasks for manual operations:

```bash
# Check all active URLs now
rails url_monitor:check_all

# Check specific URL by ID
rails url_monitor:check_url[1]

# Show status of all monitored URLs (active and inactive)
rails url_monitor:status

# Check which active URLs are ready for monitoring
rails url_monitor:check_ready

# Restart monitoring for all active URLs after server restart
rails url_monitor:start_monitoring
```

## 🏗️ Architecture

### Models

- **MonitoredUrl**: Stores URL information and monitoring metadata
- **UrlMonitoringJob**: Background job for checking URLs
- **UrlChangeMailer**: Handles email notifications

### Workflow

1. User adds a URL through the web interface (URL is automatically set to **active**)
2. Background job is scheduled to check the URL at the specified frequency
3. Job checks if URL is still **active** before processing
4. Content is fetched and hashed for change detection
5. If changes are detected:
   - Content is analyzed using ChatGPT API
   - Email notification is sent with AI analysis
   - Hash is updated for future comparisons
6. Job reschedules itself only if URL remains **active**

### Monitoring States

- **Active**: URL is being monitored at the specified frequency
- **Stopped**: Monitoring is paused, jobs skip this URL
- **Ready for Check**: Active URL whose next check time has passed

### Background Jobs

The application uses Rails' Solid Queue for background job processing:

- **UrlMonitoringJob**: Checks URLs and sends notifications
- **Smart Scheduling**: Jobs only reschedule themselves if URL remains active
- **Automatic Skipping**: Inactive URLs are skipped during job execution
- **Error Handling**: Failed jobs are retried after 5 minutes

## 🔧 Development

### Project Structure

```
app/
├── controllers/
│   └── monitored_urls_controller.rb  # CRUD operations
├── jobs/
│   └── url_monitoring_job.rb         # Background monitoring
├── mailers/
│   └── url_change_mailer.rb          # Email notifications
├── models/
│   └── monitored_url.rb              # URL monitoring logic
└── views/
    ├── layouts/
    │   └── application.html.erb       # Bootstrap layout
    ├── monitored_urls/                # URL management views
    └── url_change_mailer/             # Email templates
```

### Key Components

- **HTTParty**: For making HTTP requests to monitored URLs
- **OpenAI Ruby**: For ChatGPT API integration
- **Bootstrap 5**: For responsive UI design
- **Solid Queue**: For background job processing

## 🚀 Deployment

### Environment Setup

1. Set production environment variables:
   ```bash
   RAILS_ENV=production
   OPENAI_API_KEY=your_key
   # Email configuration
   ```

2. Configure database:
   ```bash
   rails db:create db:migrate RAILS_ENV=production
   ```

3. Start services:
   ```bash
   rails server -e production
   rails solid_queue:start
   ```

### Recommended Services

- **Web Server**: Nginx + Puma
- **Background Jobs**: Solid Queue (included)
- **Email**: SendGrid, Mailgun, or AWS SES
- **Monitoring**: New Relic, DataDog, or Bugsnag

## 📝 API

The application provides a REST API for monitored URLs:

```
GET    /monitored_urls                    # List all monitored URLs
GET    /monitored_urls/:id                # Show specific URL
POST   /monitored_urls                    # Create new monitored URL
PATCH  /monitored_urls/:id                # Update monitored URL
PATCH  /monitored_urls/:id/stop_monitoring # Stop monitoring URL
PATCH  /monitored_urls/:id/start_monitoring # Start monitoring URL
DELETE /monitored_urls/:id                # Permanently delete monitored URL
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests if applicable
5. Submit a pull request

## 📜 License

This project is licensed under the MIT License.

## 🆘 Support

For issues or questions:

1. Check the [Issues](https://github.com/yourusername/url_monitor/issues) page
2. Review the logs in `log/development.log`
3. Verify your OpenAI API key is working
4. Check email configuration in development

## 🙏 Acknowledgments

- Ruby on Rails community
- OpenAI for the ChatGPT API
- Bootstrap for the UI framework
- All contributors and users

---

Built with ❤️ using Ruby on Rails and AI
