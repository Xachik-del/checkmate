require "rails_helper"

RSpec.describe "Activity log" do
  let(:owner) { create_user(name: "Alice") }
  let(:bob) { create_user(name: "Bob") }
  let(:carol) { create_user(name: "Carol") }
  let(:checklist) { create_checklist(owner).tap { |c| create_question(c) } }
  let!(:bobs) { assign(checklist, to: bob) }
  let!(:carols) { assign(checklist, to: carol) }
  let!(:update_event) { ActivityLog.record!(:checklist_updated, actor: owner, checklist: checklist) }

  before { bobs.start! }

  def visible_to(user)
    ActivityLogPolicy::Scope.new(user, ActivityLog).resolve
  end

  it "shows the owner everything about their checklist" do
    expect(visible_to(owner)).to match_array(ActivityLog.all)
  end

  it "shows an assignee their own assignment events and checklist events only" do
    expect(visible_to(bob).pluck(:action, :assignment_id)).to contain_exactly(
      [ "assignment_created", bobs.id ], [ "assignment_started", bobs.id ], [ "checklist_updated", nil ]
    )
  end

  it "shows nothing to an unrelated user" do
    expect(visible_to(create_user(name: "Eve"))).to be_empty
  end

  it "lists events newest first" do
    expect(ActivityLog.newest_first.first.action).to eq("assignment_started")
  end

  it "filters by user" do
    sign_in owner
    get activity_logs_path, params: { user_id: bob.id }

    expect(response.body).to include("started an assignment")
    expect(response.body).not_to include("assigned the checklist to")
  end

  it "filters by checklist" do
    other = create_checklist(owner, title: "Unrelated list")
    ActivityLog.record!(:checklist_created, actor: owner, checklist: other)

    sign_in owner
    get activity_logs_path, params: { checklist_id: other.id }

    expect(response.body).to include("created the checklist")
    expect(response.body).not_to include("updated the checklist")
  end

  it "does not let a filter widen access" do
    sign_in create_user(name: "Eve")
    get activity_logs_path, params: { checklist_id: checklist.id }

    expect(response.body).to include("No activity to show")
    expect(response.body).not_to include(checklist.title)
  end

  %i[user_id checklist_id page].each do |key|
    [ [ "1" ], { "a" => "1" }, "abc" ].each do |value|
      it "does not crash on #{key}=#{value.inspect}" do
        sign_in owner
        get activity_logs_path, params: { key => value }

        expect(response).to have_http_status(:ok)
      end
    end
  end

  it "is append-only" do
    log = ActivityLog.first

    expect { log.update!(metadata: { "x" => 1 }) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect { log.destroy! }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end

  describe "pagination" do
    before do
      ActivityLog.delete_all
      120.times { ActivityLog.record!(:checklist_updated, actor: owner, checklist: checklist) }
      ActivityLog.record!(:checklist_created, actor: bob, checklist: checklist)
      sign_in owner
    end

    def events_on_page(params)
      get activity_logs_path, params: params
      Nokogiri::HTML(response.body).css("main time").size
    end

    it "makes the whole history reachable" do
      expect((1..3).map { |page| events_on_page(page: page) }).to eq([ 50, 50, 21 ])
    end

    it "keeps the filter in the page links" do
      get activity_logs_path, params: { user_id: owner.id }

      expect(response.body).to include("page=2", "user_id=#{owner.id}")
      expect(events_on_page(user_id: owner.id, page: 3)).to eq(20)
    end

    it "clamps a page number that is out of range" do
      expect(events_on_page(page: 999)).to eq(21)
      expect(events_on_page(page: -1)).to eq(50)
    end
  end

  describe "recording" do
    before { sign_in owner }

    it "logs checklist creation, update and deletion" do
      post checklists_path, params: { checklist: { title: "Fresh" } }
      fresh = Checklist.find_by!(title: "Fresh")
      patch checklist_path(fresh), params: { checklist: { title: "Renamed" } }
      delete checklist_path(fresh)

      expect(fresh.activity_logs.order(:id).pluck(:action)).to eq(%w[checklist_created checklist_updated checklist_deleted])
    end

    it "logs question changes as checklist updates" do
      post checklist_questions_path(checklist), params: { question: { prompt: "New?", question_type: "short_text" } }

      expect(checklist.activity_logs.newest_first.first.metadata).to eq("change" => "question_added")
    end

    it "rolls back the business change if the log cannot be written" do
      allow(ActivityLog).to receive(:record!).and_raise(ActiveRecord::StatementInvalid)

      expect { carols.start! }.to raise_error(ActiveRecord::StatementInvalid)
      expect(carols.reload).to be_pending
    end
  end
end
