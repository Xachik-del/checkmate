# Assignments of the current user's own checklists, including soft-deleted ones.
class OwnedAssignmentsController < ApplicationController
  def index
    authorize Assignment
    @assignments = owned_assignments.includes(:checklist, :assignee).order(created_at: :desc)
  end

  def show
    @assignment = owned_assignments.find(params[:id])
    authorize @assignment
  end

  private
    def owned_assignments
      Assignment.where(checklist_id: Current.user.checklists.select(:id))
    end
end
