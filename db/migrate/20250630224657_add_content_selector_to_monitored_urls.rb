class AddContentSelectorToMonitoredUrls < ActiveRecord::Migration[8.0]
  def change
    add_column :monitored_urls, :content_selector, :text
    add_column :monitored_urls, :initial_analysis, :text
  end
end
