# Assigning one of the current user's checklists to somebody.
class ChecklistAssignmentsController < ApplicationController
  before_action :set_checklist

  def new
    @assignment = @checklist.assignments.new
  end

  def create
    @assignee_email = assignment_params[:assignee_email]
    @assignment = Assignments::Create.new(
      checklist: @checklist,
      actor: Current.user,
      **assignment_params.to_h.symbolize_keys
    ).call

    if @assignment.persisted?
      redirect_to owned_assignment_path(@assignment), notice: "Checklist assigned."
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def set_checklist
      @checklist = Current.user.checklists.kept.find(params[:checklist_id])
      authorize @checklist, :assign?
    end

    def assignment_params
      params.expect(assignment: %i[assignee_email due_at note])
    end
end
