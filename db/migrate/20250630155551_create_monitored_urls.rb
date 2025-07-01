class CreateMonitoredUrls < ActiveRecord::Migration[8.0]
  def change
    create_table :monitored_urls do |t|
      t.text :url
      t.string :content_hash
      t.datetime :last_checked
      t.string :email
      t.text :description

      t.timestamps
    end
  end
end
