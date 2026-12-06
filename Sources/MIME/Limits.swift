/// Configurable limits on parsing to fail fast on hostile inputs.
public struct MIMELimits: Sendable, Equatable {
  /// Maximum number of header fields in a message.
  public var maxHeaders: Int
  /// Maximum number of bytes in a single header line (after unfolding).
  public var maxHeaderLineLength: Int
  /// Maximum number of MIME parts in a message tree.
  public var maxParts: Int
  /// Maximum nesting depth of multipart parts.
  public var maxDepth: Int
  /// Maximum number of bytes in a single part body.
  public var maxPartBodyLength: Int

  public init(
    maxHeaders: Int = 1000,
    maxHeaderLineLength: Int = 16 * 1024,
    maxParts: Int = 1000,
    maxDepth: Int = 32,
    maxPartBodyLength: Int = 16 * 1024 * 1024
  ) {
    self.maxHeaders = maxHeaders
    self.maxHeaderLineLength = maxHeaderLineLength
    self.maxParts = maxParts
    self.maxDepth = maxDepth
    self.maxPartBodyLength = maxPartBodyLength
  }
}

public enum LimitsError: Error, Equatable, Sendable {
  case tooManyHeaders
  case headerLineTooLong
  case tooManyParts
  case maxDepthExceeded
  case partBodyTooLarge
}
