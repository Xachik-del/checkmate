module ActivityLogsHelper
  def activity_description(log)
    case log.action
    when "checklist_created" then "created the checklist"
    when "checklist_updated" then "updated the checklist"
    when "checklist_deleted" then "deleted the checklist"
    when "assignment_created" then "assigned the checklist to #{log.metadata["assignee_name"]}"
    when "assignment_started" then "started an assignment of"
    when "assignment_completed" then "completed an assignment of"
    end
  end
end
