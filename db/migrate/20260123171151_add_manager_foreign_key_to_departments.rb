class AddManagerForeignKeyToDepartments < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :departments, :users, column: :manager_id
  end
end
