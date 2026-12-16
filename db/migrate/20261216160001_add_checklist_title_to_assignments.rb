class AddChecklistTitleToAssignments < ActiveRecord::Migration[8.1]
  def change
    add_column :assignments, :checklist_title, :string

    # Existing assignments get the current title; earlier titles were not stored anywhere.
    up_only do
      execute <<~SQL
        UPDATE assignments
        SET checklist_title = (SELECT title FROM checklists WHERE checklists.id = assignments.checklist_id)
      SQL
    end

    change_column_null :assignments, :checklist_title, false
  end
end
