class CreateTimeAdjustments < ActiveRecord::Migration[8.0]
  def change
    create_table :time_adjustments do |t|
      t.references :user, null: false, foreign_key: true
      t.references :reviewer, foreign_key: { to_table: :users }
      t.references :adjustable, polymorphic: true
      t.integer :adjustment_type, null: false
      t.integer :status, default: 0, null: false
      t.text :reason, null: false
      t.text :reviewer_notes

      # Original values (for tracking what was changed)
      t.datetime :original_started_at
      t.datetime :original_ended_at
      t.integer :original_duration_seconds

      # Requested values
      t.datetime :requested_started_at
      t.datetime :requested_ended_at
      t.integer :requested_duration_seconds
      t.date :requested_date

      t.datetime :reviewed_at
      t.timestamps
    end

    add_index :time_adjustments, [ :user_id, :status ]
    add_index :time_adjustments, [ :adjustable_type, :adjustable_id ]
    add_index :time_adjustments, :status
    add_index :time_adjustments, :reviewed_at
  end
end
