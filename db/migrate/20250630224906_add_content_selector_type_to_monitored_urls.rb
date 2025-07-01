class AddContentSelectorTypeToMonitoredUrls < ActiveRecord::Migration[8.0]
  def change
    add_column :monitored_urls, :content_selector_type, :string
  end
end
