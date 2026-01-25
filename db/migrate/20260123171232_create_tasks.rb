class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.string :title, null: false
      t.text :description
      t.references :user, foreign_key: true
      t.references :project, foreign_key: true
      t.integer :status, default: 0, null: false
      t.integer :priority, default: 1, null: false
      t.decimal :estimated_hours, precision: 6, scale: 2
      t.date :due_date

      t.timestamps
    end

    add_index :tasks, :status
    add_index :tasks, :priority
    add_index :tasks, :due_date
    add_index :tasks, [ :user_id, :status ]
    add_index :tasks, [ :project_id, :status ]
  end
end
