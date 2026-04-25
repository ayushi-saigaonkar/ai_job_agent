class ScoreJobMatchJob < ApplicationJob
  queue_as :ai

  retry_on Anthropic::Errors::APIError, wait: :polynomially_longer, attempts: 3
  discard_on ActiveRecord::RecordNotFound

  def perform(job_id)
    job = Job.find(job_id)
    match = Claude::Matcher.new.call(job: job)
    broadcast_badge(job, match)
    match
  end

  private

  def broadcast_badge(job, match)
    Turbo::StreamsChannel.broadcast_replace_to(
      "jobs:scoring",
      target:  ActionView::RecordIdentifier.dom_id(job, :score_badge),
      partial: "jobs/score_badge",
      locals:  { job: job, match: match }
    )
  end
end
