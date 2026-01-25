class CreateScreenshots < ActiveRecord::Migration[8.1]
  def change
    create_table :screenshots do |t|
      t.references :work_session, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.datetime :captured_at, null: false
      t.integer :activity_level, default: 1, null: false
      t.integer :mouse_clicks, default: 0, null: false
      t.integer :keystrokes, default: 0, null: false
      t.string :current_window_title
      t.string :current_app_name

      t.timestamps
    end

    add_index :screenshots, :captured_at
    add_index :screenshots, :activity_level
    add_index :screenshots, [ :user_id, :captured_at ]
    add_index :screenshots, [ :work_session_id, :captured_at ]
  end
end
