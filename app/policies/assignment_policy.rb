class AssignmentPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    assignee? || owner?
  end

  def start?
    assignee? && record.pending?
  end

  # Saving a draft and submitting the final answers.
  def fill?
    assignee? && record.in_progress?
  end

  # The owner sees answers only after they were submitted; drafts are private.
  def view_answers?
    (assignee? && !record.pending?) || (owner? && record.completed?)
  end

  private
    def assignee?
      record.assignee_id == user.id
    end

    def owner?
      record.checklist.user_id == user.id
    end
end
