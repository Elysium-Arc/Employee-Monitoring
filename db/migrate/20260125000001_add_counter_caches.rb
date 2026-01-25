# frozen_string_literal: true

class AddCounterCaches < ActiveRecord::Migration[8.1]
  def change
    # Department counters
    add_column :departments, :users_count, :integer, default: 0, null: false
    add_column :departments, :projects_count, :integer, default: 0, null: false

    # Project counters
    add_column :projects, :tasks_count, :integer, default: 0, null: false

    # Task counters
    add_column :tasks, :task_time_entries_count, :integer, default: 0, null: false

    # WorkSession counters
    add_column :work_sessions, :screenshots_count, :integer, default: 0, null: false
    add_column :work_sessions, :work_breaks_count, :integer, default: 0, null: false

    # User counters
    add_column :users, :tasks_count, :integer, default: 0, null: false
  end
end
