class CreateActivityLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :activity_logs do |t|
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.references :checklist, null: false, foreign_key: true
      t.references :assignment, null: true, foreign_key: true
      t.string :action, null: false
      t.json :metadata, null: false, default: {}
      t.datetime :created_at, null: false

      t.check_constraint "action IN ('checklist_created', 'checklist_updated', 'checklist_deleted', 'assignment_created', 'assignment_started', 'assignment_completed')",
        name: "activity_logs_action_valid"
    end

    add_index :activity_logs, :created_at
  end
end
