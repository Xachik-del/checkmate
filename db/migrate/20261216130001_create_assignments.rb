class CreateAssignments < ActiveRecord::Migration[8.1]
  def change
    create_table :assignments do |t|
      t.references :checklist, null: false, foreign_key: true
      t.references :assignee, null: false, foreign_key: { to_table: :users }
      t.references :assigned_by, null: false, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "pending"
      t.datetime :due_at
      t.text :note
      t.datetime :started_at
      t.datetime :completed_at

      t.timestamps

      t.check_constraint "status IN ('pending', 'in_progress', 'completed')", name: "assignments_status_valid"
      t.check_constraint "assignee_id <> assigned_by_id", name: "assignments_not_self_assigned"
      t.check_constraint "(status = 'pending') = (started_at IS NULL)", name: "assignments_started_at_matches_status"
      t.check_constraint "(status = 'completed') = (completed_at IS NOT NULL)", name: "assignments_completed_at_matches_status"
    end

    # The final guard against two open assignments of one checklist to one user, including race conditions.
    add_index :assignments, %i[checklist_id assignee_id],
      unique: true, where: "status <> 'completed'", name: "index_assignments_on_open_checklist_and_assignee"
  end
end
