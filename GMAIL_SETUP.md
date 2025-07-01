# 📧 Gmail SMTP Setup Guide

This guide will help you configure Gmail SMTP for your URL Monitor application to send email notifications.

## 🔐 Prerequisites

You need a Gmail account. **Important**: You cannot use your regular Gmail password for SMTP. You must use an "App Password" for security reasons.

## 📋 Step-by-Step Setup

### Step 1: Enable 2-Factor Authentication

Gmail App Passwords require 2-Factor Authentication to be enabled on your Google account.

1. Go to [Google Account Security](https://myaccount.google.com/security)
2. Under "Signing in to Google", click **2-Step Verification**
3. Follow the prompts to enable 2FA if not already enabled

### Step 2: Generate an App Password

1. Go to [Google Account Security](https://myaccount.google.com/security)
2. Under "Signing in to Google", click **2-Step Verification**
3. Scroll down and click **App passwords**
4. Select app: **Mail**
5. Select device: **Other (Custom name)**
6. Enter name: **URL Monitor App**
7. Click **Generate**
8. **Copy the 16-character password** (it will look like: `abcd efgh ijkl mnop`)

### Step 3: Configure Your Application

1. **Copy the environment template:**
   ```bash
   cp .env.example .env
   ```

2. **Edit your `.env` file:**
   ```bash
   nano .env
   # or
   code .env
   ```

3. **Add your Gmail credentials:**
   ```bash
   # Replace with your actual Gmail address
   GMAIL_USERNAME=your.email@gmail.com

   # Replace with the 16-character app password (include spaces or not, both work)
   GMAIL_APP_PASSWORD=abcd efgh ijkl mnop

   # Don't forget your OpenAI API key too!
   OPENAI_API_KEY=your_openai_api_key_here
   ```

### Step 4: Test the Configuration

1. **Start your Rails application:**
   ```bash
   rails server
   ```

2. **In another terminal, start background jobs:**
   ```bash
   rails solid_queue:start
   ```

3. **Add a test URL:**
   - Open http://localhost:3000
   - Click "Add New URL"
   - Use your Gmail address as the notification email
   - Add a URL that changes frequently (like a news site)
   - Set frequency to "Every 5 minutes" for quick testing

4. **Check the logs:**
   ```bash
   tail -f log/development.log
   ```

   You should see: `📧 Gmail SMTP configured for: your.email@gmail.com`

## 🧪 Testing Email Delivery

### Manual Test with Rails Console

```bash
rails console

# Test email delivery
UrlChangeMailer.content_changed(
  email: 'your.email@gmail.com',
  url: 'https://example.com',
  description: 'Test URL',
  summary: 'This is a test email from your URL Monitor app!'
).deliver_now

# If successful, you should receive an email within a few minutes
```

### Check for Common Issues

1. **Check your spam folder** - Gmail might initially mark automated emails as spam
2. **Verify credentials** - Make sure username and app password are correct
3. **Check logs** - Look for SMTP errors in `log/development.log`

## 🚨 Troubleshooting

### "Invalid credentials" error

- Double-check your Gmail username (full email address)
- Verify the App Password (16 characters, generated from Google Account settings)
- Make sure 2-Factor Authentication is enabled on your Google account

### "Authentication failed" error

- Ensure you're using an App Password, not your regular Gmail password
- Try regenerating the App Password from Google Account settings
- Check that there are no extra spaces in your `.env` file

### Emails not being delivered

- Check your spam/junk folder
- Verify the recipient email address in your monitored URLs
- Check Rails logs for SMTP errors: `tail -f log/development.log`

### Still having issues?

1. **Test with a simple SMTP client:**
   ```bash
   # Install swaks for testing
   brew install swaks  # macOS
   # or
   sudo apt-get install swaks  # Ubuntu/Debian

   # Test SMTP connection
   swaks --auth \
         --server smtp.gmail.com:587 \
         --auth-user your.email@gmail.com \
         --auth-password "your app password" \
         --to your.email@gmail.com \
         --from your.email@gmail.com \
         --header "Subject: Test Email" \
         --body "This is a test email"
   ```

2. **Check Google Account Activity:**
   - Go to [Google Account Activity](https://myaccount.google.com/security-checkup)
   - Look for any blocked sign-in attempts

## 🔒 Security Best Practices

- ✅ **DO** use App Passwords (never your regular Gmail password)
- ✅ **DO** keep your `.env` file secure and never commit it to git
- ✅ **DO** regularly rotate your App Passwords
- ❌ **DON'T** share your App Password or commit it to version control
- ❌ **DON'T** use the same App Password for multiple applications

## 📱 Alternative: Using a Dedicated Email Account

For production applications, consider creating a dedicated Gmail account:

1. Create a new Gmail account like `urlmonitor.notifications@gmail.com`
2. Enable 2FA and generate an App Password for this account
3. Use this dedicated account for all your application's email notifications

This approach provides better security and easier management.

## ✅ Verification Checklist

- [ ] 2-Factor Authentication enabled on Gmail account
- [ ] App Password generated and copied
- [ ] `.env` file created with correct Gmail credentials
- [ ] OpenAI API key also configured in `.env`
- [ ] Rails server started and shows "Gmail SMTP configured" message
- [ ] Background jobs running (`rails solid_queue:start`)
- [ ] Test URL added with your Gmail address
- [ ] Email received successfully (check spam folder)

## 🎉 Success!

Once configured, your URL Monitor will automatically send beautiful HTML email notifications when content changes are detected on your monitored URLs. The emails will include:

- 📧 **Professional formatting** with your app branding
- 🤖 **AI-powered summaries** of what changed
- 🔗 **Direct links** to the monitored URLs
- 📊 **Monitoring details** and next check times

Happy monitoring! 🚀
