# frozen_string_literal: true

#  Copyright (c) 2026, Jungwacht Blauring Schweiz. This file is part of
#  hitobito_jubla and licensed under the Affero General Public License version 3
#  or later. See the COPYING file at the top-level directory or at
#  https://github.com/hitobito/hitobito_jubla.

module Qualis
  # Gives everybody who ever received the source qualification (Zusatz Scharleitung)
  # the target qualification (Scharleitungskurs) as well (jubla#268).
  class CopyScharleitungskurs
    FALLBACK_ORIGIN = "Ausbildungskonzept 2027"

    def initialize(source_kind_id:, target_kind_id:, dry_run: false)
      @source_kind = QualificationKind.find(source_kind_id)
      @target_kind = QualificationKind.find(target_kind_id)
      @dry_run = dry_run
    end

    def run
      Qualification.transaction do
        say("Dry run, all changes will be rolled back") if @dry_run
        sources = latest_sources
        say_with_time("Creating #{@target_kind.label} qualifications for " \
                      "#{sources.size} people with #{@source_kind.label}") do
          sources.each { |source| create(source) }
          sources.size
        end
        raise ActiveRecord::Rollback if @dry_run
      end
    end

    private

    # Latest qualification per person, as that is the one shown in the UI for
    # qualifications without expiry. People already holding the target are left alone.
    def latest_sources
      Qualification
        .where(qualification_kind_id: @source_kind.id)
        .where.not(person_id: Qualification.where(qualification_kind_id: @target_kind.id)
                                           .select(:person_id))
        .select("DISTINCT ON (person_id) qualifications.*")
        .order(:person_id, start_at: :desc, id: :desc)
        .to_a
    end

    # create! rather than insert_all: finish_at, validations and PaperTrail
    # versions then behave exactly as when a qualification is added in the UI.
    def create(source)
      Qualification.create!(person_id: source.person_id,
        qualification_kind: @target_kind,
        start_at: source.start_at,
        qualified_at: source.start_at,
        origin: source.origin.presence || FALLBACK_ORIGIN)
    end

    def say_with_time(message)
      say(message)
      result = nil
      elapsed = ActiveSupport::Benchmark.realtime { result = yield }
      say("%.4fs" % elapsed, true)
      say("#{result} rows", true) if result.is_a?(Integer)
      result
    end

    def say(message, subitem = false)
      puts "#{subitem ? "   ->" : "--"} #{message}" # rubocop:disable Rails/Output
    end
  end
end
