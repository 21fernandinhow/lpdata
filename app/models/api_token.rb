# A long-lived credential its owner issues for machines: the MCP server, the
# asset upload command, scripts. It is worth what the account is worth, never
# expires, and stops working the moment its owner deletes it. Only the digest
# is stored; the token itself is shown once, when it is issued.
class ApiToken < ApplicationRecord
  # Tells an API token apart from a JWT access token in the same Bearer header,
  # and makes a leaked one recognizable to secret scanners.
  PREFIX = "lpd_".freeze

  belongs_to :user

  validates :name, presence: true, length: { maximum: 100 }

  # Called on a user's association, so the record belongs to that user.
  # Returns [record, token]; the record is unsaved when it is invalid.
  def self.issue(name:)
    token = "#{PREFIX}#{SecureRandom.urlsafe_base64(32)}"
    api_token = create(name: name, token_digest: digest(token))

    [ api_token, token ]
  end

  def self.authenticate(token)
    return unless token.to_s.start_with?(PREFIX)

    api_token = find_by(token_digest: digest(token))
    return unless api_token

    api_token.update_column(:last_used_at, Time.current)
    api_token.user
  end

  # The API token in an Authorization header, or nil when the header carries
  # anything else, such as a JWT access token.
  def self.from_authorization(header)
    token = header.to_s.delete_prefix("Bearer ")
    return if token == header.to_s

    token if token.start_with?(PREFIX)
  end

  def self.digest(token)
    Digest::SHA256.hexdigest(token)
  end
  private_class_method :digest
end
