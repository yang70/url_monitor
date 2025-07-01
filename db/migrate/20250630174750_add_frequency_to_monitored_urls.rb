class AddFrequencyToMonitoredUrls < ActiveRecord::Migration[8.0]
  def change
    add_column :monitored_urls, :frequency_minutes, :integer, default: 30, null: false
    add_index :monitored_urls, :frequency_minutes
  end
end
