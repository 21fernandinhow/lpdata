module McpTools
  class GetAssetUploadCommand < Base
    tool_name "get_asset_upload_command"
    title "Build the asset upload command"
    description <<~DESCRIPTION
      Returns a shell command that uploads a local file to LPData. It does not
      transfer any bytes itself: this server is remote and cannot read your
      disk, and a real image sent inline would have to be written out token by
      token.

      Run the returned command as it is, in a shell that already has
      `LPDATA_TOKEN` and optionally `LPDATA_URL` in its environment.
      `LPDATA_TOKEN` is an LPData API token, the same kind this MCP session
      authenticates with. The shell expands the variable, so the command text
      never contains the token. Do not print, echo or paste the token anywhere.

      The shell environment is not the MCP client configuration: a client
      launched from an application icon or an editor extension does not inherit
      a login shell, so `LPDATA_TOKEN` can be missing here even though this
      session authenticated fine. Check with `printenv LPDATA_TOKEN` before
      running the command. With the variable empty the upload still goes out and
      takes a 401 saying "You need to sign in or sign up before continuing": that
      means an empty environment, not a revoked token, so fix the environment.
      A 401 saying "Invalid or revoked API token" means the token itself is
      wrong or was revoked.

      The command prints the uploaded asset as JSON. Take its `public_url` and
      use it as the `value` of a `hosted_file` Editable Field.
    DESCRIPTION

    input_schema(
      properties: {
        file_path: {
          type: "string",
          description: "Path of the file to upload, on the machine where the command will run."
        }
      },
      required: %w[file_path]
    )

    def self.call(file_path:, server_context: nil)
      text_response(<<~COMMAND)
        FILE=#{shell_quote(file_path)}

        curl -s -X POST "${LPDATA_URL:-https://api.lpdata.io}/assets" \\
          -H "Authorization: Bearer $LPDATA_TOKEN" -F "asset[file]=@$FILE"
      COMMAND
    end

    # Single quotes so a path with spaces or shell metacharacters survives.
    def self.shell_quote(value)
      "'#{value.to_s.gsub("'", "'\\\\''")}'"
    end
    private_class_method :shell_quote
  end
end
