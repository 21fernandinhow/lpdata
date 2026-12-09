module McpTools
  class GetPublicContent < Base
    tool_name "get_public_content"
    title "Read the published content"
    description <<~DESCRIPTION
      Reads a landing page by its `public_id` and returns the Content Document
      raw, with no envelope around it: byte for byte what a Consuming
      Application receives from `GET /landing_pages/<public_id>`. Use it to
      confirm what readers actually see.

      The read is public and not scoped to the authenticated account. Unlike
      the public endpoint, it has no rate limit: the API token already
      identifies the caller.

      #{ContentDocumentContract::POINTER}
    DESCRIPTION

    input_schema(
      properties: {
        public_id: {
          type: "integer",
          description: "Public identifier of the landing page, not its management id."
        }
      },
      required: %w[public_id]
    )

    def self.call(public_id:, server_context: nil)
      landing_page = LandingPage.find_by(public_id: public_id)
      return not_found_response("Landing page") unless landing_page

      text_response(JSON.pretty_generate(landing_page.current_data))
    end
  end
end
