class CreateActivityLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :activity_logs do |t|
      t.references :user, null: false, foreign_key: true
      t.references :work_session, foreign_key: true
      t.integer :activity_type, null: false
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :activity_logs, :activity_type
    add_index :activity_logs, :created_at
    add_index :activity_logs, [ :user_id, :created_at ]
    add_index :activity_logs, [ :work_session_id, :activity_type ]
  end
end
