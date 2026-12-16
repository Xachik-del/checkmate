class User < ApplicationRecord
  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :checklists, dependent: :restrict_with_exception
  has_many :assignments, foreign_key: :assignee_id, inverse_of: :assignee, dependent: :restrict_with_exception
  has_many :assigned_checklists, through: :assignments, source: :checklist

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email_address, presence: true, uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
end
