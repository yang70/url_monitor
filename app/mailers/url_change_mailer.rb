class UrlChangeMailer < ApplicationMailer
  default from: 'noreply@urlmonitor.com'

  def content_changed(monitored_url, analysis)
    @monitored_url = monitored_url
    @analysis = analysis
    @url = monitored_url.url
    @description = monitored_url.description
    @checked_at = monitored_url.last_checked

    mail(
      to: monitored_url.email,
      subject: "Content Changed: #{@description}"
    )
  end
end
