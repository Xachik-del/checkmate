class ChecklistPolicy < ApplicationPolicy
  def index?
    true
  end

  def create?
    true
  end

  def show?
    owner_of_kept_checklist?
  end

  def update?
    owner_of_kept_checklist?
  end

  def destroy?
    owner_of_kept_checklist?
  end

  def assign?
    owner_of_kept_checklist?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.kept.where(user_id: user.id)
    end
  end

  private
    def owner_of_kept_checklist?
      record.user_id == user.id && !record.deleted?
    end
end
