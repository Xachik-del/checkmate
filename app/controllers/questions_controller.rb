class QuestionsController < ApplicationController
  before_action :set_checklist
  before_action :set_question, only: %i[edit update destroy move]

  def new
    @question = @checklist.questions.new(question_type: "short_text")
  end

  def create
    @question = @checklist.questions.new(question_params)

    if with_log("question_added") { @question.save }
      redirect_to @checklist, notice: "Question added."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if with_log("question_updated") { @question.update(question_params) }
      redirect_to @checklist, notice: "Question updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    with_log("question_deleted") { @question.destroy! }
    redirect_to @checklist, notice: "Question deleted.", status: :see_other
  end

  def move
    direction = params.expect(:direction)
    with_log("questions_reordered") { @question.move(direction) }
    redirect_to @checklist, status: :see_other
  end

  private
    # Changing the questions is a change of the checklist, logged in the same transaction.
    def with_log(change)
      Question.transaction do
        next false unless yield

        ActivityLog.record!(:checklist_updated, actor: Current.user, checklist: @checklist, metadata: { change: change })
        true
      end
    end

    def set_checklist
      @checklist = Current.user.checklists.kept.find(params[:checklist_id])
      authorize @checklist, :update?
    end

    def set_question
      @question = @checklist.questions.find(params[:id])
    end

    def question_params
      params.expect(question: %i[prompt question_type required options_text])
    end
end
