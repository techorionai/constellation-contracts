namespace Constellation.Helpdesk;

/** The SLA policy of one ticket priority. A target that is not present has no timer. */
@friendlyName("SlaPolicy")
model SlaPolicy {
  /** Priority that the policy applies to. */
  priority: TicketPriority;

  /** Target time of the first response, in minutes. */
  @minValue(1)
  @maxValue(525600)
  firstResponseMinutes?: int32;

  /** Target time of the resolution, in minutes. */
  @minValue(1)
  @maxValue(525600)
  resolutionMinutes?: int32;

  /** Time when the policy was changed. */
  updatedAt: utcDateTime;
}

/** Request to replace an SLA policy. A target that is not in the body has no timer after the change. */
@friendlyName("SlaPolicyUpdate")
model SlaPolicyUpdate {
  /** Target time of the first response, in minutes. */
  @minValue(1)
  @maxValue(525600)
  firstResponseMinutes?: int32;

  /** Target time of the resolution, in minutes. */
  @minValue(1)
  @maxValue(525600)
  resolutionMinutes?: int32;
}

/** The 4 SLA policies. The order is `urgent`, `high`, `normal`, `low`. It is not a cursor page. */
@friendlyName("SlaPolicyList")
model SlaPolicyList {
  /** The policies. */
  @minItems(4)
  @maxItems(4)
  items: SlaPolicy[];
}

/**
 * The state of one SLA timer of a ticket.
 * A timer runs only if `completedAt`, `stoppedAt`, and `pausedAt` are not present and `breached` is `false`.
 * `completedAt` is the time when the target was met.
 * `stoppedAt` is the time when the timer stopped with no completion. It is only for `firstResponse`.
 * `paused` is `true` only for `resolution` while the status of the ticket is `pending`.
 * `pausedAt` is present only while `paused` is `true`. It is the start of the current pause.
 * While `paused` is `true`, `dueAt` is the due time from before the pause, and the time left is `dueAt - pausedAt`.
 */
@friendlyName("SlaTarget")
model SlaTarget {
  /** Time when the target is due. */
  dueAt: utcDateTime;

  /** Time when the target was met. */
  completedAt?: utcDateTime;

  /** Time when the timer stopped with no completion. */
  stoppedAt?: utcDateTime;

  /** True if the target breached. A breach is final. */
  breached: boolean;

  /** True while the timer pauses. */
  paused: boolean;

  /** Start of the current pause. Only while `paused` is `true`. */
  pausedAt?: utcDateTime;
}

/**
 * The SLA state of a ticket. It is present when the ticket has a timer.
 * A ticket of a priority with no target, or a ticket from before the release with SLA timers, has no `sla`.
 *
 * Rules of the timers:
 * The timers count calendar time.
 * The first response completes at the first `agent_reply` of the ticket.
 * The resolution completes at the first change to `resolved` or `closed`.
 * Stop rule: a change to `resolved` or `closed` before the first reply stops the first response timer.
 * `stoppedAt` is the time of the change, and `completedAt` is not present. A later reply does not complete a stopped target.
 * Pause rule: the resolution timer pauses while the status is `pending`. While it pauses, `dueAt` does not change.
 * At the end of the pause, `dueAt` moves by the time of the pause.
 * Priority change: a change of the priority applies the new policy to each target that is not complete, not stopped, and not breached.
 * Case 1: the new policy has no target. `sla` does not show the target, and the target has no timer.
 * Case 2: the ticket has no target and the new policy has one. A new target starts with `dueAt = createdAt + new target`, plus the paused time for the resolution.
 * This applies to the first response only if the ticket has no `agent_reply` and is not resolved or closed.
 * It applies to the resolution only if the ticket is not resolved or closed.
 * Case 3: the new `dueAt` is in the past. The target breaches at once. The service marks it and writes `helpdesk.sla.breached`.
 * A change of a policy applies only to new tickets and to later priority changes.
 * A breach is final. A ticket that opens again gets no new timer.
 */
@friendlyName("TicketSla")
model TicketSla {
  /** Timer of the first response. */
  firstResponse?: SlaTarget;

  /** Timer of the resolution. */
  resolution?: SlaTarget;
}
