class RenameBreaksToWorkBreaks < ActiveRecord::Migration[8.1]
  def change
    rename_table :breaks, :work_breaks
  end
end
