class CreateTaskTimeEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :task_time_entries do |t|
      t.references :task, null: false, foreign_key: true
      t.references :work_session, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.datetime :started_at, null: false
      t.datetime :ended_at
      t.integer :duration_seconds, default: 0, null: false
      t.text :notes

      t.timestamps
    end

    add_index :task_time_entries, :started_at
    add_index :task_time_entries, [ :user_id, :started_at ]
    add_index :task_time_entries, [ :task_id, :started_at ]
  end
end
