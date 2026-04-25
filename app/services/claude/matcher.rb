module Claude
  # Scores a single job against the candidate profile via Claude.
  # Persists the result as a JobMatch (idempotent — re-scoring overwrites).
  class Matcher
    MAX_TOKENS = 600

    TOOL = {
      name: "record_match",
      description: "Record the candidate-vs-job match assessment.",
      input_schema: {
        type: "object",
        additionalProperties: false,
        properties: {
          score: {
            type: "integer",
            minimum: 0,
            maximum: 100,
            description: "Overall fit score (0-100). Most realistic matches are 40-70; reserve >85 for genuinely strong fits."
          },
          reasoning: {
            type: "string",
            description: "2-4 sentence explanation grounded in specifics from the JD and the candidate profile."
          },
          strengths: {
            type: "array",
            items: { type: "string" },
            minItems: 1,
            maxItems: 5,
            description: "1-5 brief bullets — the candidate's strongest fit signals for this role."
          },
          gaps: {
            type: "array",
            items: { type: "string" },
            minItems: 0,
            maxItems: 5,
            description: "0-5 brief bullets — requirements the candidate does not currently meet."
          }
        },
        required: %w[score reasoning strengths gaps]
      }
    }.freeze

    def initialize(client: Claude::Client.new)
      @client = client
    end

    def call(job:, profile: CandidateProfile.instance)
      result = @client.call(
        system:     build_system(profile),
        user:       build_user(job),
        tool:       TOOL,
        max_tokens: MAX_TOKENS
      )

      persist!(job: job, profile: profile, result: result)
    rescue StandardError => e
      record_failure!(job: job, profile: profile, error: e)
      raise
    end

    private

    def build_system(profile)
      <<~PROMPT.strip
        You are a senior technical recruiter scoring how well a candidate matches a job.

        Score 0-100 considering:
        - Skill overlap with the JD's must-haves
        - Seniority match (intern/junior/mid/senior/staff/principal)
        - Role-type alignment (backend / fullstack / SRE / etc.)
        - Years of experience vs requirement
        Be honest. Most realistic matches are 40-70. Reserve >85 for genuinely strong fits.
        Cite specifics from the JD and the candidate profile in your reasoning.
        Strengths: 1-5 brief bullets — the candidate's strongest signals for this role.
        Gaps: 0-5 brief bullets — requirements the candidate does not currently meet.

        ## Candidate profile

        Name:             #{profile.full_name}
        Headline:         #{profile.headline}
        Location:         #{profile.location}
        Years experience: #{profile.years_experience}
        Skills:           #{profile.skills.join(', ')}
        Desired roles:    #{profile.desired_roles.join(', ')}

        Summary:
        #{profile.summary}

        Resume (Markdown):
        #{profile.base_resume}
      PROMPT
    end

    def build_user(job)
      <<~PROMPT.strip
        Score this job for the candidate above.

        Title:    #{job.title}
        Company:  #{job.company}
        Location: #{job.location}#{job.remote ? ' (Remote)' : ''}
        Seniority: #{job.seniority}
        Employment type: #{job.employment_type}
        Salary: #{job.salary_range || 'unspecified'}
        Tagged skills: #{job.skills.join(', ')}

        Job description:
        #{job.description}
      PROMPT
    end

    def persist!(job:, profile:, result:)
      input = result.input
      score = input["score"].to_i

      match = JobMatch.find_or_initialize_by(job: job)
      match.assign_attributes(
        candidate_profile:   profile,
        score:               score,
        verdict:             JobMatch.verdict_for(score),
        reasoning:           input["reasoning"],
        strengths:           Array(input["strengths"]),
        gaps:                Array(input["gaps"]),
        model:               result.model,
        prompt_tokens:       result.input_tokens,
        completion_tokens:   result.output_tokens,
        cached_input_tokens: result.cache_read_input_tokens,
        scored_at:           Time.current,
        last_error:          nil
      )
      match.save!
      match
    end

    def record_failure!(job:, profile:, error:)
      match = JobMatch.find_or_initialize_by(job: job)
      match.candidate_profile ||= profile
      match.last_error = "#{error.class}: #{error.message}"
      match.save(validate: false) if match.candidate_profile
    end
  end
end
