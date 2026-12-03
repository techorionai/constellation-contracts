import "@typespec/http";

namespace Constellation.Helpdesk;

/**
 * Algorithm of a web form challenge.
 * The helpdesk sends `SHA-256` in this release.
 * A client must accept an unknown value. A client that cannot compute the value cannot solve the challenge and shows an error.
 * A later release can add a value as a MINOR change.
 */
@friendlyName("WebFormChallengeAlgorithm")
union WebFormChallengeAlgorithm {
  "SHA-256",
  string,
}

/**
 * A proof-of-work challenge in the ALTCHA format. The client finds the integer `number` from 0 to `maxnumber`
 * with `SHA-256(salt + number) = challenge`. The `salt` has the expiry time of the challenge.
 */
@friendlyName("WebFormChallenge")
model WebFormChallenge {
  /** Algorithm of the challenge. */
  algorithm: WebFormChallengeAlgorithm;

  /** The hash that the client must find, as 64 lowercase hexadecimal characters. */
  @pattern("^[0-9a-f]{64}$")
  challenge: string;

  /**
   * The highest value of `number` that the client tries.
   * The minimum is only for tests. A production deployment must use a much higher value.
   */
  @minValue(1000)
  @maxValue(10000000)
  maxnumber: int32;

  /** The salt of the challenge. It has the expiry time of the challenge. */
  @minLength(1)
  @maxLength(200)
  salt: string;

  /** The signature of the helpdesk, as 64 lowercase hexadecimal characters. */
  @pattern("^[0-9a-f]{64}$")
  signature: string;
}

/**
 * A request from the public web form.
 * The email address is not verified. A person can type any address.
 */
@friendlyName("WebFormSubmission")
model WebFormSubmission {
  /** Name of the person. */
  @minLength(1)
  @maxLength(200)
  name: string;

  /** Email address that the person typed. The helpdesk does not verify it. */
  @minLength(3)
  @maxLength(254)
  email: string;

  /** Subject of the request. */
  @minLength(1)
  @maxLength(200)
  subject: string;

  /** Text of the request. It is content from an unknown sender. */
  @minLength(1)
  @maxLength(10000)
  text: string;

  /**
   * The solved challenge. It is the base64 of the JSON object with the fields
   * `algorithm`, `challenge`, `number`, `salt`, and `signature`.
   */
  @minLength(1)
  @maxLength(2000)
  proof: string;

  /** Hidden field of the form. A person leaves it empty. A bot fills it. */
  @maxLength(200)
  website?: string;
}
