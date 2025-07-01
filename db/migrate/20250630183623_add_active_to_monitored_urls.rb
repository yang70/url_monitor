class AddActiveToMonitoredUrls < ActiveRecord::Migration[8.0]
  def change
    add_column :monitored_urls, :active, :boolean, default: true, null: false
    add_index :monitored_urls, :active
  end
end
