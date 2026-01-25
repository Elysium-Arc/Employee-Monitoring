class CreateNotificationPreferences < ActiveRecord::Migration[8.0]
  def change
    create_table :notification_preferences do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }

      # In-app toggles
      t.boolean :in_app_long_idle, default: true
      t.boolean :in_app_missed_shift, default: true
      t.boolean :in_app_extended_break, default: true
      t.boolean :in_app_session_auto_ended, default: true
      t.boolean :in_app_adjustment_requested, default: true
      t.boolean :in_app_adjustment_resolved, default: true

      # Email toggles (disabled by default, can be enabled later)
      t.boolean :email_long_idle, default: false
      t.boolean :email_missed_shift, default: true
      t.boolean :email_extended_break, default: false
      t.boolean :email_session_auto_ended, default: true
      t.boolean :email_adjustment_requested, default: true
      t.boolean :email_adjustment_resolved, default: true

      # Thresholds (in minutes)
      t.integer :idle_threshold_minutes, default: 30
      t.integer :break_threshold_minutes, default: 60

      # Quiet hours
      t.time :quiet_hours_start
      t.time :quiet_hours_end

      t.timestamps
    end

  end
end
