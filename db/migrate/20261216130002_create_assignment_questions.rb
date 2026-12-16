class CreateAssignmentQuestions < ActiveRecord::Migration[8.1]
  def change
    create_table :assignment_questions do |t|
      t.references :assignment, null: false, foreign_key: true, index: false
      t.references :source_question, null: true, foreign_key: { to_table: :questions, on_delete: :nullify }
      t.text :prompt, null: false
      t.string :question_type, null: false
      t.boolean :required, null: false, default: false
      t.json :options, null: false, default: []
      t.integer :position, null: false

      t.timestamps

      t.check_constraint "question_type IN ('checkbox', 'radio', 'short_text', 'long_text')",
        name: "assignment_questions_type_valid"
    end

    add_index :assignment_questions, %i[assignment_id position]
  end
end
