class AddShiftSettingsToDepartments < ActiveRecord::Migration[8.0]
  def change
    add_column :departments, :expected_shift_start, :time, default: "09:00"
    add_column :departments, :shift_grace_period_minutes, :integer, default: 30
  end
end
