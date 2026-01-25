class CreateNotifications < ActiveRecord::Migration[8.0]
  def change
    create_table :notifications do |t|
      t.references :recipient, null: false, foreign_key: { to_table: :users }
      t.references :actor, foreign_key: { to_table: :users }
      t.references :notifiable, polymorphic: true
      t.integer :notification_type, null: false
      t.string :title, null: false
      t.text :message
      t.jsonb :metadata, default: {}
      t.datetime :read_at
      t.datetime :emailed_at
      t.timestamps
    end

    add_index :notifications, [ :recipient_id, :read_at ]
    add_index :notifications, [ :recipient_id, :notification_type ]
    add_index :notifications, [ :notifiable_type, :notifiable_id ]
    add_index :notifications, :created_at
  end
end
