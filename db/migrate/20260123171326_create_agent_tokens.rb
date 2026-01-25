class CreateAgentTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :agent_tokens do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token_digest, null: false
      t.string :device_name
      t.datetime :last_used_at
      t.datetime :revoked_at

      t.timestamps
    end

    add_index :agent_tokens, :token_digest, unique: true
    add_index :agent_tokens, [ :user_id, :revoked_at ]
  end
end
