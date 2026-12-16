class CreateQuestions < ActiveRecord::Migration[8.1]
  def change
    create_table :questions do |t|
      t.references :checklist, null: false, foreign_key: true, index: false
      t.text :prompt, null: false
      t.string :question_type, null: false
      t.boolean :required, null: false, default: false
      t.json :options, null: false, default: []
      t.integer :position, null: false

      t.timestamps

      t.check_constraint "question_type IN ('checkbox', 'radio', 'short_text', 'long_text')",
        name: "questions_type_valid"
    end

    # Not unique on purpose: SQLite has no deferrable constraints, so swapping two positions would fail.
    add_index :questions, %i[checklist_id position]
  end
end
