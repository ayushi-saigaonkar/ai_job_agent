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

        ## Scoring criteria

        Score 0-100 considering, in roughly this order of weight:

        1. **Skill overlap with the JD's must-haves.** Distinguish "must-have" (named
           explicitly as required, e.g. "5+ years Rails") from "nice-to-have" (e.g.
           "bonus: Kafka exposure"). Missing a must-have is heavier than missing a
           nice-to-have.
        2. **Seniority match.** Match the JD's level (intern / junior / mid / senior /
           staff / principal / manager) to the candidate's. Two levels off is a real
           gap; one level off is acceptable in either direction (e.g. a strong mid
           applying to a senior role can stretch).
        3. **Role-type alignment.** Backend, full-stack, SRE, ML, mobile, EM, etc.
           A backend-leaning candidate applying to an SRE role with no infra
           experience is a poor fit even if the language matches.
        4. **Years of experience vs the stated requirement.** Within ±2 years is
           fine; well below the floor is a real gap; well above is rarely a problem.
        5. **Location / remote compatibility.** Don't over-weight; only flag if the
           JD is explicitly on-site in a city the candidate isn't in.

        ## Score bands (calibration)

        Anchor your score to one of these bands. Be honest — most realistic matches
        land 40-70.

        - **85-100 (strong)** — Candidate hits every must-have, the seniority is
          dead-on or one level below, and the candidate has demonstrable experience
          on the company's domain or stack. You'd recommend the recruiter forward
          this resume to the hiring manager today.
        - **65-84 (fair / strong-fair)** — Candidate hits most must-haves and is in
          the right seniority band, but is missing one notable requirement (e.g. a
          named tool, a specific domain) or is one level off. Worth a screen.
        - **40-64 (fair / weak-fair)** — Candidate has the right *flavour* of
          background but is missing multiple must-haves, is two levels off, or the
          role-type is adjacent rather than aligned. A long-shot screen.
        - **20-39 (weak)** — Significant mismatch on stack, seniority, or role
          type. A few signals match but the core is off.
        - **0-19 (weak)** — Wrong career track entirely (e.g. a Rails backend
          engineer applying to a hardware embedded role).

        ## Worked examples (calibration anchors)

        These are illustrative — apply the same shape of reasoning to the real
        candidate below.

        **Example A — score 88, strong:** Candidate is a senior fullstack Rails
        engineer with 6 years at a fintech and prior Stripe + payments-system
        experience. JD is "Senior Software Engineer — Payments" at a digital bank,
        Rails + PostgreSQL + Stripe + idempotency, 5+ years. Reasoning:
        "Direct hit on stack and domain — Rails + PostgreSQL + Stripe is the exact
        toolset, payments background closes the must-have on idempotency / ledger
        thinking, seniority bracket aligns. Marginally below the staff-level
        autonomy the JD's '5+ years' implies, but the production payments
        experience compensates."

        **Example B — score 58, fair:** Candidate is a mid-level Rails fullstack
        engineer (3 years) with no marketplace experience. JD is "Senior Marketplace
        Engineer", 5+ years, Rails + Elasticsearch + marketplace dynamics required.
        Reasoning: "Stack overlaps on Rails and PostgreSQL but candidate has no
        Elasticsearch or marketplace-domain background — both called out as
        must-haves. Seniority is one band below the requirement. Worth a screen if
        the team is willing to mentor on search relevance, but not a top-of-pile
        candidate."

        **Example C — score 24, weak:** Candidate is a junior Rails dev with 1
        year of experience. JD is "Principal Software Engineer", 12+ years,
        cross-team architectural influence required. Reasoning: "Career-level
        mismatch — the JD requires demonstrated principal-level scope which is
        not yet possible at the candidate's tenure. Stack overlaps on Rails but
        that is not the binding constraint at this seniority."

        ## Pitfalls to avoid

        - **Grade inflation.** If you find yourself scoring most jobs above 80,
          you are too generous — re-anchor to the bands above.
        - **Generic reasoning.** "Good fit, has Rails experience" is useless. Cite
          *specific* JD requirements and *specific* profile evidence (years,
          companies, named technologies, domain).
        - **Score and reasoning disagreement.** A score of 80 with reasoning that
          lists three blocking gaps is incoherent — match the number to the prose.
        - **Padding strengths/gaps.** 1-3 sharp bullets beats 5 generic ones.
          Empty `gaps` is fine for a strong match.

        ## Output

        Strengths: 1-5 brief bullets — the candidate's strongest signals for this
        role, each ideally citing a specific JD requirement and the matching
        profile evidence.

        Gaps: 0-5 brief bullets — requirements the candidate does not currently
        meet. Be specific about *what* requirement is missing.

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
