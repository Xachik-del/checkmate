# Assignments from the assignee's point of view.
class AssignmentsController < ApplicationController
  before_action :set_assignment, except: :index
  before_action :ensure_not_completed, only: %i[save_draft complete]

  rescue_from Assignment::InvalidTransition do |error|
    redirect_to @assignment, alert: error.message, status: :see_other
  end

  def index
    authorize Assignment
    @assignments = Current.user.assignments.includes(:checklist, :assigned_by).order(created_at: :desc)
  end

  def show
    authorize @assignment
    @values = saved_values
    @errors = {}
  end

  def start
    # A double click or a stale tab: the assignment is already started or finished.
    raise Assignment::InvalidTransition, "This assignment has already been started." unless @assignment.pending?

    authorize @assignment
    @assignment.start!
    redirect_to @assignment, notice: "Assignment started.", status: :see_other
  end

  def save_draft
    authorize @assignment, :fill?
    respond_with_result @assignment.save_draft(submitted_values), notice: "Draft saved."
  end

  def complete
    authorize @assignment, :fill?
    errors = Assignments::Complete.new(
      assignment: @assignment, actor: Current.user, answers: submitted_values
    ).call
    respond_with_result errors, notice: "Answers submitted."
  end

  private
    def set_assignment
      @assignment = Current.user.assignments.find(params[:id])
    end

    def ensure_not_completed
      return unless @assignment.completed?

      raise Assignment::InvalidTransition, "This assignment is completed and can no longer be changed."
    end

    # The keys are dynamic question ids and the values may be strings or arrays,
    # so the whole hash is handed to AnswerValidator, which checks ids, types and options.
    # It is never mass-assigned to a model.
    def submitted_values
      answers = params[:answers]
      answers.is_a?(ActionController::Parameters) ? answers.to_unsafe_h : {}
    end

    def saved_values
      @assignment.assignment_questions.includes(:answer).to_h do |question|
        [ question.id.to_s, question.answer&.value ]
      end
    end

    def respond_with_result(errors, notice:)
      if errors.empty?
        redirect_to @assignment, notice: notice, status: :see_other
      else
        @values = submitted_values
        @errors = errors
        render :show, status: :unprocessable_content
      end
    end
end
