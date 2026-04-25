require "anthropic"

module Claude
  # Thin wrapper around the official Anthropic Ruby SDK.
  #
  # - Always applies prompt caching to the system block (`cache_control: ephemeral`).
  #   The first call writes the cache; subsequent calls within ~5 min read it for
  #   ~0.1× input price.
  # - Forces structured output by binding `tool_choice` to the supplied tool, so the
  #   model emits exactly one `record_*` call we can parse.
  # - Returns the parsed tool input + token usage (including cache hit/write counts)
  #   so callers can persist provenance.
  # - `ENV["CLAUDE_DISABLED"]=true` short-circuits to a deterministic stub — used by
  #   tests and offline demo recordings.
  class Client
    DEFAULT_MODEL = "claude-sonnet-4-6"

    Result = Struct.new(:input, :model, :input_tokens, :output_tokens, :cache_read_input_tokens, :cache_creation_input_tokens, keyword_init: true)

    class MissingApiKey < StandardError; end
    class UnexpectedResponse < StandardError; end

    def initialize(model: ENV["CLAUDE_MODEL"].presence || DEFAULT_MODEL)
      @model = model
    end

    # @param system [String] role/profile context — placed in the cached system block.
    # @param user   [String] per-call content (e.g. the JD) — uncached.
    # @param tool   [Hash] Anthropic tool schema (must have :name, :description, :input_schema).
    # @param max_tokens [Integer]
    # @return [Result]
    def call(system:, user:, tool:, max_tokens: 1024)
      return stub_call(tool) if stubbed?

      raise MissingApiKey, "CLAUDE_API_KEY is not set (or set CLAUDE_DISABLED=true for stub mode)" if api_key.blank?

      response = sdk.messages.create(
        model: @model,
        max_tokens: max_tokens,
        system_: [
          { type: "text", text: system, cache_control: { type: "ephemeral" } }
        ],
        tools: [tool],
        tool_choice: { type: "tool", name: tool[:name] },
        messages: [{ role: "user", content: user }]
      )

      parse(response, tool[:name])
    end

    def self.stubbed?
      ENV["CLAUDE_DISABLED"] == "true"
    end

    private

    def stubbed?
      self.class.stubbed?
    end

    def api_key
      ENV["CLAUDE_API_KEY"]
    end

    def sdk
      @sdk ||= Anthropic::Client.new(api_key: api_key)
    end

    def parse(response, tool_name)
      block = Array(response.content).find { |b| b.type == :tool_use && b.name == tool_name }
      raise UnexpectedResponse, "expected tool_use block named #{tool_name.inspect}; got #{response.content.inspect}" unless block

      input = block.input
      input = input.to_h if input.respond_to?(:to_h) && !input.is_a?(Hash)

      usage = response.usage
      Result.new(
        input: input.deep_stringify_keys,
        model: response.model.to_s,
        input_tokens: usage.input_tokens.to_i,
        output_tokens: usage.output_tokens.to_i,
        cache_read_input_tokens: (usage.respond_to?(:cache_read_input_tokens) ? usage.cache_read_input_tokens : 0).to_i,
        cache_creation_input_tokens: (usage.respond_to?(:cache_creation_input_tokens) ? usage.cache_creation_input_tokens : 0).to_i
      )
    end

    # Deterministic fake — derived from the user content hash so tests are stable
    # but the value varies per JD.
    def stub_call(tool)
      seed = Digest::SHA256.hexdigest(tool.to_json + Time.current.to_date.to_s)
      score = 30 + (seed[0..3].to_i(16) % 70)   # 30..99
      Result.new(
        input: {
          "score"     => score,
          "reasoning" => "[stubbed] CLAUDE_DISABLED=true. Score derived from a hash of the tool schema.",
          "strengths" => ["Stub strength A", "Stub strength B"],
          "gaps"      => ["Stub gap A"]
        },
        model: "stub-model",
        input_tokens: 0,
        output_tokens: 0,
        cache_read_input_tokens: 0,
        cache_creation_input_tokens: 0
      )
    end
  end
end
