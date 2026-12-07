import "@typespec/http";

using Constellation.Common;

namespace Constellation.Helpdesk;

/**
 * Type of the principal of a team member.
 * A client must accept an unknown value in a response. A later release can add a value as a MINOR change.
 * The closed schema of the event data `TicketAssignedData` applies to the producer only. A consumer must accept an unknown `assigneeType`.
 */
@friendlyName("TeamPrincipalType")
union TeamPrincipalType {
  "user",
  "agent",
}

/** A team of the helpdesk. A team has members. A ticket can have a team. */
@friendlyName("Team")
model Team {
  /** ID of the team. A UUID in lowercase text form. */
  id: ResourceId;

  /** Name of the team. The name is unique. The service ignores case when it compares names. */
  @minLength(1)
  @maxLength(100)
  name: string;

  /** Description of the team. */
  @minLength(1)
  @maxLength(500)
  description?: string;

  /** Number of members of the team. A team has a maximum of 200 members. */
  @minValue(0)
  @maxValue(200)
  memberCount: int32;

  /** Time when the team was created. */
  createdAt: utcDateTime;

  /** Time when the team was changed. */
  updatedAt: utcDateTime;
}

/** Request to create a team. */
@friendlyName("TeamCreate")
model TeamCreate {
  /** Name of the team. The name is unique. The service ignores case when it compares names. */
  @minLength(1)
  @maxLength(100)
  name: string;

  /** Description of the team. */
  @minLength(1)
  @maxLength(500)
  description?: string;
}

/**
 * Request to change a team. A field that is not present does not change. The request needs at least one field.
 * A client cannot clear the description. To change it, send a new description of 1 to 500 characters.
 */
@friendlyName("TeamUpdate")
model TeamUpdate {
  /** Name of the team. The name is unique. The service ignores case when it compares names. */
  @minLength(1)
  @maxLength(100)
  name?: string;

  /** Description of the team. */
  @minLength(1)
  @maxLength(500)
  description?: string;
}

/** One page of teams. The order is `name` in lowercase, compared by Unicode code point, then `id`. */
model TeamPage is CursorPage<Team>;

/** A member of a team. */
@friendlyName("TeamMember")
model TeamMember {
  /** ID of the principal. A UUID in lowercase text form. */
  principalId: ResourceId;

  /** Type of the principal. */
  principalType: TeamPrincipalType;

  /** Time when the principal became a member. */
  addedAt: utcDateTime;
}

/** Request to add a member to a team. */
@friendlyName("TeamMemberAdd")
model TeamMemberAdd {
  /** Type of the principal. */
  principalType: TeamPrincipalType;
}

/** All members of a team. The order is `addedAt`. It is not a cursor page. A team has a maximum of 200 members. */
@friendlyName("TeamMemberList")
model TeamMemberList {
  /** The members. */
  @minItems(0)
  @maxItems(200)
  items: TeamMember[];
}
