class CreateChecklists < ActiveRecord::Migration[8.1]
  def change
    create_table :checklists do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.datetime :deleted_at

      t.timestamps

      t.check_constraint "length(trim(title)) > 0", name: "checklists_title_not_blank"
    end
  end
end
