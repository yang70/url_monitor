class MonitoredUrlsController < ApplicationController
  before_action :set_monitored_url, only: [:show, :edit, :update, :destroy, :stop_monitoring, :start_monitoring]

  def index
    @monitored_urls = MonitoredUrl.all.order(created_at: :desc)
  end

  def show
  end

  def new
    @monitored_url = MonitoredUrl.new
  end

  def create
    @monitored_url = MonitoredUrl.new(monitored_url_params)

    if @monitored_url.save
      # Start monitoring job
      UrlMonitoringJob.perform_later(@monitored_url.id)
      redirect_to @monitored_url, notice: 'URL monitoring started successfully!'
    else
      render :new
    end
  end

  def edit
  end

  def update
    if @monitored_url.update(monitored_url_params)
      redirect_to @monitored_url, notice: 'URL monitor updated successfully!'
    else
      render :edit
    end
  end

  def destroy
    @monitored_url.destroy
    redirect_to monitored_urls_path, notice: 'URL monitor deleted successfully!'
  end

  def stop_monitoring
    @monitored_url.stop_monitoring!
    redirect_to @monitored_url, notice: 'Monitoring stopped successfully!'
  end

  def start_monitoring
    @monitored_url.start_monitoring!
    redirect_to @monitored_url, notice: 'Monitoring started successfully!'
  end

  private

  def set_monitored_url
    @monitored_url = MonitoredUrl.find(params[:id])
  end

  def monitored_url_params
    params.require(:monitored_url).permit(:url, :email, :description, :frequency_minutes)
  end
end
