module Assignments
  # Validates and stores the final answers and completes the assignment, all in one transaction.
  # Returns a hash of validation errors, empty on success.
  class Complete
    def initialize(assignment:, actor:, answers:)
      @assignment = assignment
      @actor = actor
      @answers = answers
    end

    def call
      authorize!

      assignment.with_lock do
        unless assignment.in_progress?
          raise Assignment::InvalidTransition, "Only an assignment in progress can be completed"
        end

        validator = AnswerValidator.new(assignment.assignment_questions, answers, final: true)
        next validator.errors unless validator.valid?

        assignment.store_answers(validator.values)
        assignment.complete!
        ActivityLog.record!(:assignment_completed,
          actor: actor, checklist: assignment.checklist, assignment: assignment)
        {}
      end
    end

    private
      attr_reader :assignment, :actor, :answers

      def authorize!
        return if assignment.assignee_id == actor.id

        raise Pundit::NotAuthorizedError, "only the assignee can submit this assignment"
      end
  end
end
