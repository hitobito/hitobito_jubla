#  Copyright (c) 2026, Jungwacht Blauring Schweiz. This file is part of
#  hitobito_jubla and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_jubla.

require "spec_helper"

describe PeopleController, type: :controller do
  render_views

  let(:person) { roles(:flock_leader).person }
  let(:flock) { groups(:innerroden) }
  let(:dom) { Capybara::Node::Simple.new(response.body) }

  let(:camp) do
    Fabricate(:camp, name: "Sommerlager", dates: [Event::Date.new(start_at: 1.week.from_now)])
  end
  let(:course) do
    Fabricate(:jubla_course, name: "Gruppenleiterkurs", dates: [Event::Date.new(start_at: 1.week.from_now)])
  end

  before { sign_in(person) }

  describe "GET#show" do
    it "lists coached camp and course exactly once with role name" do
      participate(camp, Event::Camp::Role::Coach, person)
      participate(course, Event::Course::Role::Advisor, person)

      get :show, params: {group_id: flock.id, id: person.id}

      expect(dom).to have_link camp.name, count: 1
      expect(dom).to have_link "Coach", count: 1
      expect(dom).to have_link course.name, count: 1
      expect(dom).to have_link "Kurscoach", count: 1
    end

    it "lists camp with participant role when another person coaches it" do
      participate(camp, Event::Camp::Role::Coach, people(:top_leader))
      participate(camp, Event::Role::Participant, person)

      get :show, params: {group_id: flock.id, id: person.id}

      expect(dom).to have_link camp.name, count: 1
      expect(dom).to have_link "Teilnehmer*in", count: 1
      expect(dom).not_to have_link "Coach"
    end
  end

  def participate(event, role_type, participant)
    Fabricate(
      :event_role,
      type: role_type.sti_name,
      participation: Fabricate(:event_participation, event:, participant:)
    )
  end
end
