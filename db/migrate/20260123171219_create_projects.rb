class CreateProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |t|
      t.string :name, null: false
      t.text :description
      t.references :department, foreign_key: true
      t.integer :status, default: 0, null: false
      t.date :deadline

      t.timestamps
    end

    add_index :projects, :status
    add_index :projects, :deadline
    add_index :projects, [ :department_id, :status ]
  end
end
