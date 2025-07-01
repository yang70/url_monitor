# 🚀 AWS Deployment Guide for URL Monitor

This guide covers multiple ways to deploy your Rails URL Monitor application to AWS with both web server and background jobs running.

## 📋 Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** configured (`aws configure`)
3. **Docker** installed locally
4. **Environment variables** set up

## 🎯 Deployment Options

### Option 1: AWS Elastic Beanstalk (Easiest)

**Best for:** Simple deployments, minimal AWS knowledge required

```bash
# 1. Install EB CLI
pip install awsebcli

# 2. Initialize EB application
eb init -p ruby-3.2 url-monitor

# 3. Create environment
eb create production

# 4. Deploy
eb deploy
```

**Features:**
- ✅ Automatic scaling
- ✅ Load balancing
- ✅ Health monitoring
- ✅ Both web and worker processes
- ✅ Managed updates

### Option 2: AWS ECS with Fargate (Recommended)

**Best for:** Production applications, better control, cost-effective

#### Setup Steps:

1. **Create ECR Repository:**
   ```bash
   aws ecr create-repository --repository-name url-monitor
   ```

2. **Set up secrets in AWS Secrets Manager:**
   ```bash
   # Rails master key
   aws secretsmanager create-secret \
     --name "url-monitor/rails-master-key" \
     --secret-string "your-master-key"

   # OpenAI API key
   aws secretsmanager create-secret \
     --name "url-monitor/openai-api-key" \
     --secret-string "your-openai-key"

   # Gmail credentials
   aws secretsmanager create-secret \
     --name "url-monitor/gmail-username" \
     --secret-string "your-gmail@gmail.com"

   aws secretsmanager create-secret \
     --name "url-monitor/gmail-password" \
     --secret-string "your-app-password"
   ```

3. **Create ECS Cluster:**
   ```bash
   aws ecs create-cluster --cluster-name url-monitor-cluster
   ```

4. **Deploy using the script:**
   ```bash
   # Update aws/web-task-definition.json and aws/worker-task-definition.json with your account ID
   ./bin/deploy_to_ecs
   ```

**Features:**
- ✅ Separate web and worker containers
- ✅ Auto-scaling
- ✅ High availability
- ✅ Cost optimization
- ✅ Detailed logging

### Option 3: AWS EC2 with systemd (Most Control)

**Best for:** Custom requirements, maximum control

#### Setup Steps:

1. **Launch EC2 instance** (Ubuntu 22.04 LTS recommended)

2. **Install dependencies:**
   ```bash
   # On EC2 instance
   sudo apt update
   sudo apt install -y curl git build-essential libsqlite3-dev

   # Install rbenv and Ruby
   curl -fsSL https://github.com/rbenv/rbenv-installer/raw/HEAD/bin/rbenv-installer | bash
   rbenv install 3.2.2
   rbenv global 3.2.2
   ```

3. **Deploy application:**
   ```bash
   # Clone your repo
   git clone https://github.com/your-username/url-monitor.git
   cd url-monitor

   # Install gems
   bundle install --deployment --without development test

   # Set up database
   RAILS_ENV=production bundle exec rails db:prepare

   # Precompile assets
   RAILS_ENV=production bundle exec rails assets:precompile
   ```

4. **Install systemd services:**
   ```bash
   # Copy service files
   sudo cp aws/url-monitor-web.service /etc/systemd/system/
   sudo cp aws/url-monitor-worker.service /etc/systemd/system/

   # Enable and start services
   sudo systemctl enable url-monitor-web url-monitor-worker
   sudo systemctl start url-monitor-web url-monitor-worker
   ```

### Option 4: Kamal (Modern Rails Way)

**Best for:** Modern Rails deployments, Docker-based

```bash
# 1. Update config/deploy.yml with your server IP
# 2. Deploy
kamal deploy
```

## 🔧 Environment Configuration

### Production Environment Variables

Create `/home/deploy/url_monitor/.env.production`:

```bash
RAILS_ENV=production
RAILS_MASTER_KEY=your-master-key-here
OPENAI_API_KEY=your-openai-api-key
GMAIL_USERNAME=your-email@gmail.com
GMAIL_APP_PASSWORD=your-gmail-app-password
APP_HOST=yourdomain.com
RAILS_MAX_THREADS=5
```

### Database Configuration

For production with persistent storage, consider:

1. **AWS RDS** (PostgreSQL/MySQL) for shared database
2. **EFS** for shared SQLite files
3. **S3** for backups

Update `config/database.yml` for production:

```yaml
production:
  primary:
    adapter: postgresql  # or mysql2
    database: url_monitor_production
    host: your-rds-endpoint.amazonaws.com
    username: <%= ENV['DATABASE_USERNAME'] %>
    password: <%= ENV['DATABASE_PASSWORD'] %>
```

## 📊 Monitoring and Logging

### CloudWatch Integration

All deployment options include CloudWatch logging. View logs:

```bash
# ECS logs
aws logs tail /ecs/url-monitor --follow

# EC2 logs
sudo journalctl -u url-monitor-web -f
sudo journalctl -u url-monitor-worker -f
```

### Health Checks

The application includes health check endpoints:
- `GET /monitored_urls` - Basic health check
- `GET /health` - Detailed status (add this endpoint if needed)

## 🔒 Security Considerations

1. **Secrets Management:** Use AWS Secrets Manager or Parameter Store
2. **VPC Configuration:** Deploy in private subnets
3. **Security Groups:** Restrict access to necessary ports only
4. **SSL/TLS:** Use Application Load Balancer with SSL certificates
5. **IAM Roles:** Follow principle of least privilege

## 💰 Cost Optimization

### ECS Fargate (Recommended)
- **Web:** 1 task (0.25 vCPU, 0.5 GB) ≈ $15/month
- **Worker:** 1 task (0.25 vCPU, 0.5 GB) ≈ $15/month
- **Total:** ≈ $30/month + data transfer

### EC2 t3.micro
- **Instance:** ≈ $8.50/month (free tier eligible)
- **Storage:** ≈ $1/month
- **Total:** ≈ $10/month

## 🚀 Quick Start (ECS Recommended)

1. **Set up AWS CLI and Docker**
2. **Update task definition files** with your account ID
3. **Create secrets** in AWS Secrets Manager
4. **Run deployment script:**
   ```bash
   ./bin/deploy_to_ecs
   ```
5. **Create ECS services** in AWS Console or CLI
6. **Set up Application Load Balancer** for web access

## 📞 Support

For deployment issues:
1. Check CloudWatch logs
2. Verify environment variables
3. Test locally first with `RAILS_ENV=production`
4. Ensure all secrets are properly configured

Your URL Monitor will be running with both web interface and background job processing! 🎯
