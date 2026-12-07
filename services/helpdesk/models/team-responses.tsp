import "@typespec/http";

using Http;

namespace Constellation.Helpdesk;

/** A Team response with the no-store headers. */
@friendlyName("TeamResponse")
model TeamResponse {
  /** Status of the response. */
  @statusCode statusCode: 200;

  ...HelpdeskNoStoreHeaders;

  /** The team. */
  @body body: Team;
}

/** A created Team response with the no-store headers. */
@friendlyName("TeamCreatedResponse")
model TeamCreatedResponse {
  /** Status of the response. */
  @statusCode statusCode: 201;

  ...HelpdeskNoStoreHeaders;

  /** The new team. */
  @body body: Team;
}

/** A page response with the no-store headers. */
@friendlyName("TeamPageResponse")
model TeamPageResponse {
  /** Status of the response. */
  @statusCode statusCode: 200;

  ...HelpdeskNoStoreHeaders;

  /** The page. */
  @body body: TeamPage;
}

/** A TeamMember response with the no-store headers. */
@friendlyName("TeamMemberResponse")
model TeamMemberResponse {
  /** Status of the response. */
  @statusCode statusCode: 200;

  ...HelpdeskNoStoreHeaders;

  /** The member. */
  @body body: TeamMember;
}

/** A member list response with the no-store headers. */
@friendlyName("TeamMemberListResponse")
model TeamMemberListResponse {
  /** Status of the response. */
  @statusCode statusCode: 200;

  ...HelpdeskNoStoreHeaders;

  /** The members. */
  @body body: TeamMemberList;
}

/** A 204 response with the no-store headers. */
@friendlyName("HelpdeskNoContent")
model HelpdeskNoContent {
  /** Status of the response. */
  @statusCode statusCode: 204;

  ...HelpdeskNoStoreHeaders;
}
