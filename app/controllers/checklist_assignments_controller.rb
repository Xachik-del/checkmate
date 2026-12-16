# Assigning one of the current user's checklists to somebody.
class ChecklistAssignmentsController < ApplicationController
  before_action :set_checklist
  before_action :set_assignee_options

  def new
    @assignment = @checklist.assignments.new
  end

  def create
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

    # Only names are shown; users who share a name are told apart by id.
    def set_assignee_options
      users = User.where.not(id: Current.user.id).order(:name, :id).to_a
      name_counts = users.map(&:name).tally

      @assignee_options = users.map do |user|
        label = name_counts[user.name] > 1 ? "#{user.name} (##{user.id})" : user.name
        [ label, user.id ]
      end
    end

    def assignment_params
      params.expect(assignment: %i[assignee_id due_at note])
    end
end
