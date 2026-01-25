# frozen_string_literal: true

class MakeTaskOptionalOnTimeEntries < ActiveRecord::Migration[8.1]
  def change
    change_column_null :task_time_entries, :task_id, true

    add_index :task_time_entries, [ :user_id, :started_at ],
              where: "task_id IS NULL",
              name: "index_time_entries_without_task"
  end
end
