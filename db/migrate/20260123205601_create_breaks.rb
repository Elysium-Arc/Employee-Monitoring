class CreateBreaks < ActiveRecord::Migration[8.1]
  def change
    create_table :breaks do |t|
      t.references :work_session, null: false, foreign_key: true
      t.datetime :started_at, null: false
      t.datetime :ended_at

      t.timestamps
    end

    add_index :breaks, [ :work_session_id, :started_at ]
    add_index :breaks, [ :work_session_id, :ended_at ], where: "ended_at IS NULL", name: "index_breaks_on_active"
  end
end
