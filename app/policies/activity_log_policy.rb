class ActivityLogPolicy < ApplicationPolicy
  def index?
    true
  end

  class Scope < ApplicationPolicy::Scope
    # - owners see the whole history of their checklists;
    # - assignees see the events of their own assignments,
    #   plus the lifecycle events of checklists that were assigned to them.
    # Events of other people's assignments stay hidden.
    def resolve
      scope.where(checklist_id: user.checklists.select(:id))
        .or(scope.where(assignment_id: user.assignments.select(:id)))
        .or(scope.where(assignment_id: nil, checklist_id: user.assignments.select(:checklist_id)))
    end
  end
end
