class CreateWorkSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :work_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.datetime :started_at, null: false
      t.datetime :ended_at
      t.integer :status, default: 0, null: false
      t.integer :total_active_seconds, default: 0, null: false
      t.integer :total_idle_seconds, default: 0, null: false
      t.text :notes

      t.timestamps
    end

    add_index :work_sessions, :started_at
    add_index :work_sessions, :status
    add_index :work_sessions, [ :user_id, :status ]
    add_index :work_sessions, [ :user_id, :started_at ]
  end
end
