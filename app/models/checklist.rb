class Checklist < ApplicationRecord
  belongs_to :user
  has_many :questions, -> { order(:position, :id) }, dependent: :restrict_with_exception
  has_many :assignments, dependent: :restrict_with_exception
  has_many :activity_logs, dependent: :restrict_with_exception

  # An explicit scope instead of default_scope: assignments and history
  # must still be able to load a deleted checklist.
  scope :kept, -> { where(deleted_at: nil) }

  validates :title, presence: true, length: { maximum: 255 }
  validates :description, length: { maximum: 5000 }

  def deleted?
    deleted_at.present?
  end

  def soft_delete!
    update!(deleted_at: Time.current)
  end
end
