##############################################################################
# terraform-msgraph-access-package-assignment-policy — variables.tf
#
# Mirrors the Microsoft Graph accessPackageAssignmentPolicy resource type's documented writable
# surface (https://learn.microsoft.com/graph/api/resources/accesspackageassignmentpolicy?view=graph-rest-1.0),
# cross-checked against the Create operation page
# (https://learn.microsoft.com/graph/api/entitlementmanagement-post-assignmentpolicies?view=graph-rest-1.0)
# and the Update operation page
# (https://learn.microsoft.com/graph/api/accesspackageassignmentpolicy-update?view=graph-rest-1.0) —
# not the msgraph provider's own schema (msgraph_resource has none of its own to mirror — see
# this suite's "What makes msgraph modules different" convention).
#
# CRITICAL — Update is PUT (full-object replace), not PATCH (see main.tf, update_method = "PUT",
# confirmed via the Update page's documented "PUT /identityGovernance/entitlementManagement/
# assignmentPolicies/{id}" HTTP request). Every variable below is rendered into body on EVERY apply,
# including nested optional objects rendered as null/empty defaults, never conditionally omitted —
# omitting a key Graph previously held a real value for would silently clear it back to empty/default
# on the next apply. See main.tf's header comment for the full restatement of this gotcha.
#
# Deliberately excluded from this schema (this is a standalone module — the lightweight SCOPE.md is
# embedded in this module's design record, no separate SCOPE.md file exists):
# - `allDirectoryAgentIdentities` value of allowedTargetScope — confirmed present on the resource-type
# and Update pages but ABSENT from the Create page's documented enum list. Per this suite's
# "never invent/include an unconfirmed enum value" convention, this module's validation{} omits it.
# Revisit if a future Graph update adds it to the Create page.
# - `accessPackageNotificationSettings` (accessPackageNotificationSettings.isAssignmentNotificationDisabled)
# and `questions` (accessPackageQuestion collection) — both real, documented properties that the
# Update page's request body table also lists, but out of this module's first-cut deep-typing scope
# per its authoring instructions (which named requestorSettings, requestApprovalSettings,
# reviewSettings, specificAllowedTargets, and automaticRequestSettings as the properties to deep-type).
# NOT rendered in body at all. CAUTION: because Update is a full PUT, do not configure either of
# these two properties on a policy managed by this module via the portal, Graph Explorer, or any
# other out-of-band path — this module's PUT payload never includes these keys, and Graph's exact
# behavior for a key entirely absent from a PUT body (as opposed to present-and-null) has not been
# independently re-verified for these two properties in this authoring pass.
# - `customExtensionStageSettings` — the resource type page lists this as a `$expand`-supporting
# relationship, not confirmed as part of the Create/Update request body's writable surface in this
# pass. Excluded rather than guessed.
# - `createdDateTime`, `modifiedDateTime`, `id`, `catalog` (relationship) — read-only, Graph-computed.
# - `reviewSettings.schedule.recurrence`'s `firstDayOfWeek` / `index` / `recurrenceTimeZone` — real
# `patternedRecurrence` properties (used for relativeMonthly/relativeYearly "first/last <weekday>"
# semantics and custom timezones), deliberately excluded from this v1 schema to keep recurrence
# modeling scoped to the interval/daily/weekly/monthly/yearly cadences actually uses for access
# reviews. Flagged here, not silently dropped — extend `review_settings.schedule.recurrence_*`
# variables if a caller needs relative-day-of-week recurrence.
##############################################################################

variable "access_package_id" {
 type = string
 description = <<-EOT
 The `id` of the accessPackage this policy belongs to (Microsoft Graph accessPackageAssignmentPolicy
 resource type, accessPackage relationship — "Only the id property is required"). Required. Consumed
 by id from the sibling `access-package` module's output — never reached into that module directly.

 Provider gotcha — documented-immutable, not force-new-enforced: the Create operation documents this
 reference as required to already exist; there is no supported path in Graph's own Update
 documentation for reassigning an existing policy to a different access package. The `msgraph`
 provider's generic `msgraph_resource` has no per-body-key ForceNew/immutability concept of its own
 (`body` is a free-form map from the provider's perspective), and — consistent with how this catalog's
 other confirmed-immutable properties are handled (e.g. `terraform-msgraph-group`'s `mailNickname`,
 `terraform-msgraph-service-principal`'s `appId`) — this module deliberately does not add a `lifecycle{}`
 / `replace_triggered_by` workaround for it. A change to this value on an existing policy is attempted
 by the provider as an in-place PUT and is expected to be rejected by Graph at apply time, not caught
 at plan time.
 EOT

 validation {
 condition = length(var.access_package_id) > 0
 error_message = "var.access_package_id must not be an empty string (Microsoft Graph accessPackageAssignmentPolicy resource type, accessPackage.id relationship)."
 }
}

variable "display_name" {
 type = string
 description = <<-EOT
 The display name of the policy (Microsoft Graph accessPackageAssignmentPolicy resource type,
 displayName property).
 EOT

 validation {
 condition = length(var.display_name) > 0
 error_message = "var.display_name must not be an empty string (Microsoft Graph accessPackageAssignmentPolicy resource type, displayName property)."
 }
}

variable "description" {
 type = string
 default = null
 description = <<-EOT
 The description of the policy (Microsoft Graph accessPackageAssignmentPolicy resource type,
 description property). Optional.
 EOT
}

variable "allowed_target_scope" {
 type = string
 default = "notSpecified"
 description = <<-EOT
 Who is allowed to be assigned/request the access package through this policy (Microsoft Graph
 accessPackageAssignmentPolicy resource type, allowedTargetScope property — allowedTargetScope enum).
 Optional per the Create operation page. Legal values (confirmed against the Create page's documented
 request-body enum — exactly these ten; `allDirectoryAgentIdentities` is present on the resource-type/
 Update pages but deliberately excluded here since it is absent from the Create page's enum list, see
 this file's header comment): "notSpecified", "specificDirectoryUsers",
 "specificConnectedOrganizationUsers", "specificDirectoryServicePrincipals", "allMemberUsers",
 "allDirectoryUsers", "allDirectoryServicePrincipals", "allConfiguredConnectedOrganizationUsers",
 "allExternalUsers", "unknownFutureValue".

 secure default: defaults to "notSpecified" — the most restrictive documented value (no principal
 can be assigned through this policy until the caller explicitly widens the scope). This is a
 deliberate hardening choice layered on top of Graph's own documented optionality, per
 this suite's secure-by-default convention. Rendered on every PUT update regardless of whether the
 caller set it — see main.tf's PUT-full-replace gotcha.
 EOT

 validation {
 condition = contains([
 "notSpecified",
 "specificDirectoryUsers",
 "specificConnectedOrganizationUsers",
 "specificDirectoryServicePrincipals",
 "allMemberUsers",
 "allDirectoryUsers",
 "allDirectoryServicePrincipals",
 "allConfiguredConnectedOrganizationUsers",
 "allExternalUsers",
 "unknownFutureValue",
 ], var.allowed_target_scope)
 error_message = "var.allowed_target_scope must be one of: \"notSpecified\", \"specificDirectoryUsers\", \"specificConnectedOrganizationUsers\", \"specificDirectoryServicePrincipals\", \"allMemberUsers\", \"allDirectoryUsers\", \"allDirectoryServicePrincipals\", \"allConfiguredConnectedOrganizationUsers\", \"allExternalUsers\", \"unknownFutureValue\" (Microsoft Graph accessPackageAssignmentPolicy resource type, allowedTargetScope property — \"allDirectoryAgentIdentities\" is deliberately excluded, confirmed absent from the Create operation's documented enum list). Got: \"${var.allowed_target_scope}\"."
 }
}

variable "specific_allowed_targets" {
 type = map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 }))
 default = {}
 description = <<-EOT
 The principals that can be assigned access from an access package through this policy (Microsoft
 Graph accessPackageAssignmentPolicy resource type, specificAllowedTargets property — a `subjectSet`
 collection). Each entry is one of the two subtypes documented as valid for this property:

 - `type = "singleUser"` → set `user_id` (Graph `#microsoft.graph.singleUser`, userId property)
 - `type = "groupMembers"` → set `group_id` (Graph `#microsoft.graph.groupMembers`, groupId property)

 Keyed by a caller-chosen stable string (never used as a Graph identifier itself) so adding/removing
 one target does not perturb the others' rendered order in `main.tf`'s `for` expression. `user_id` /
 `group_id` are consumed by id from the sibling `user` / `group` modules — never reached into those
 modules directly. Defaults to an empty map (no specific targets) — meaningful only when
 `allowed_target_scope` is one of the `specific*` values.
 EOT

 validation {
 condition = alltrue([
 for k, t in var.specific_allowed_targets: contains(["singleUser", "groupMembers"], t.type)
 ])
 error_message = "Every var.specific_allowed_targets[*].type must be one of: \"singleUser\", \"groupMembers\" (Microsoft Graph subjectSet collection subtypes documented as valid for accessPackageAssignmentPolicy.specificAllowedTargets)."
 }

 validation {
 condition = alltrue([
 for k, t in var.specific_allowed_targets:
 t.type == "singleUser" ? (try(t.user_id, null) != null && try(t.group_id, null) == null): true
 ])
 error_message = "Every var.specific_allowed_targets[*] with type = \"singleUser\" must set user_id and must not set group_id (Microsoft Graph singleUser resource type, userId property)."
 }

 validation {
 condition = alltrue([
 for k, t in var.specific_allowed_targets:
 t.type == "groupMembers" ? (try(t.group_id, null) != null && try(t.user_id, null) == null): true
 ])
 error_message = "Every var.specific_allowed_targets[*] with type = \"groupMembers\" must set group_id and must not set user_id (Microsoft Graph groupMembers resource type, groupId property)."
 }
}

variable "automatic_request_settings" {
 type = object({
 request_access_for_allowed_targets = optional(bool, true)
 remove_access_when_target_leaves_allowed_targets = optional(bool, true)
 grace_period_before_access_removal = optional(string)
 })
 default = null
 description = <<-EOT
 Settings for an AUTOMATIC assignment policy (Microsoft Graph accessPackageAssignmentPolicy resource
 type, automaticRequestSettings property — accessPackageAutomaticRequestSettings). Per Graph's own
 documented behavior, this property's mere PRESENCE (not a boolean flag elsewhere in the object)
 distinguishes an auto-assignment policy from a request-based one: "This property is only present for
 an auto assignment policy; if absent, this is a request-based policy."

 Leave this variable at its default `null` for a request-based policy (the far more common case, and
 where `requestor_settings` / `request_approval_settings` govern who can request and how requests are
 approved). Set it to a real object — even `{}`, which fills every nested field from its own secure
 default below — to make this an AUTOMATIC assignment policy instead.

 Nested fields, all optional with Graph-sensible defaults:
 - `request_access_for_allowed_targets` (bool, default `true`) — accessPackageAutomaticRequestSettings.requestAccessForAllowedTargets
 - `remove_access_when_target_leaves_allowed_targets` (bool, default `true`) — accessPackageAutomaticRequestSettings.removeAccessWhenTargetLeavesAllowedTargets
 - `grace_period_before_access_removal` (ISO 8601 duration string, e.g. "P7D", default `null`) — accessPackageAutomaticRequestSettings.gracePeriodBeforeAccessRemoval

 PERMISSION-TIER FORK (documented, not structurally enforced by the API schema or this module's type
 system — see this module's SCOPE.md-equivalent "Design decisions" section): AUTOMATIC assignment policies
 specifically require the Identity Governance Administrator directory role, stricter than the general
 Access package manager / Catalog owner roles sufficient for request-based policies. Nothing in this
 variable's type prevents a caller lacking that role from setting it — the failure surfaces only at
 apply time as a Graph 403.
 EOT
}

variable "expiration" {
 type = object({
 type = string
 end_date_time = optional(string)
 duration = optional(string)
 })
 description = <<-EOT
 The expiration pattern for assignments created through this policy (Microsoft Graph
 accessPackageAssignmentPolicy resource type, expiration property — expirationPattern, the same
 shared type used by terraform-msgraph-pim-eligible-role-assignment). Required — no Terraform-level
 default is set here deliberately: Graph documents no platform default for this property, and neither
 of the two "always-expires" / "never-expires" postures is unambiguously the more secure choice
 (permanent access is a standing-access risk; no expiration schedule specified is not the same
 documented value as noExpiration), so this module declines to invent one — the caller must choose
 explicitly, per this suite's "never invent, flag the gap" convention.

 `type` — expirationPatternType, CONFIRMED as a four-value closed enum via a direct fetch of the
 expirationPattern resource type page: "notSpecified" (no expiration schedule was specified),
 "noExpiration" (the requestor did not wish the access to expire), "afterDateTime" (access expires
 after `end_date_time`), "afterDuration" (access expires after `duration` relative to grant time).

 `end_date_time` — DateTimeOffset (ISO 8601 / RFC 3339, e.g. "2027-01-01T00:00:00Z"). Set only when
 `type = "afterDateTime"`. Must not be set together with `duration`.

 `duration` — ISO 8601 duration (e.g. "PT3H", "P90D"). Set only when `type = "afterDuration"`. Must
 not be set together with `end_date_time`.
 EOT

 validation {
 condition = contains(["notSpecified", "noExpiration", "afterDateTime", "afterDuration"], var.expiration.type)
 error_message = "var.expiration.type must be one of: \"notSpecified\", \"noExpiration\", \"afterDateTime\", \"afterDuration\" (Microsoft Graph expirationPattern resource type, type property — expirationPatternType enum, confirmed exhaustive against https://learn.microsoft.com/graph/api/resources/expirationpattern?view=graph-rest-1.0#properties). Got: \"${var.expiration.type}\"."
 }

 validation {
 condition = var.expiration.type == "afterDuration" ? try(var.expiration.duration, null) != null: true
 error_message = "var.expiration.duration must be set when var.expiration.type = \"afterDuration\" (Microsoft Graph expirationPattern resource type, duration property is \"Required when the type property is afterDuration\")."
 }

 validation {
 condition = var.expiration.type == "afterDateTime" ? try(var.expiration.end_date_time, null) != null: true
 error_message = "var.expiration.end_date_time must be set when var.expiration.type = \"afterDateTime\" (Microsoft Graph expirationPattern resource type, endDateTime property)."
 }

 validation {
 condition = !(try(var.expiration.duration, null) != null && try(var.expiration.end_date_time, null) != null)
 error_message = "var.expiration.duration and var.expiration.end_date_time are mutually exclusive — Graph's expirationPattern resource type documents that if duration is specified, endDateTime should not be present."
 }
}

##############################################################################
# requestorSettings — accessPackageAssignmentRequestorSettings (v1.0)
##############################################################################

variable "requestor_settings" {
 type = object({
 allow_custom_assignment_schedule = optional(bool, false)
 enable_on_behalf_requestors_to_add_access = optional(bool, false)
 enable_on_behalf_requestors_to_remove_access = optional(bool, false)
 enable_on_behalf_requestors_to_update_access = optional(bool, false)
 enable_targets_to_self_add_access = optional(bool, false)
 enable_targets_to_self_remove_access = optional(bool, false)
 enable_targets_to_self_update_access = optional(bool, false)
 on_behalf_requestors = optional(map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 })), {})
 })
 default = {}
 description = <<-EOT
 Additional settings to select who can create a request for an access package assignment through
 this policy, and what they can include in their request (Microsoft Graph
 accessPackageAssignmentPolicy resource type, requestorSettings property —
 accessPackageAssignmentRequestorSettings, v1.0). Required by the Update operation's full-PUT
 payload — rendered on every apply regardless of whether the caller overrides any field (see
 main.tf's PUT-full-replace gotcha). This module supplies a Terraform-level default object (`{}`)
 whose every nested field resolves to its own secure default below, so an empty call still produces
 a syntactically complete, maximally-restrictive requestorSettings object.

 secure default (empty call = no one can self-request and no on-behalf-of requesting is enabled):
 every `enable_*` / `allow_*` boolean below defaults to `false`. Graph itself documents no platform
 default for these booleans (each is described only in terms of what `false` means, not which value
 Graph applies when omitted) — this module's all-`false` default is a deliberate hardening choice
 on top of that documentation gap, not a Graph-documented default being mirrored.

 - `allow_custom_assignment_schedule` (bool, default `false`) — accessPackageAssignmentRequestorSettings.allowCustomAssignmentSchedule. `false` means the requestor isn't permitted to include a custom schedule in their request.
 - `enable_on_behalf_requestors_to_add_access` / `..._remove_access` / `..._update_access` (bool, default `false` each) — enableOnBehalfRequestorsToAddAccess / enableOnBehalfRequestorsToRemoveAccess / enableOnBehalfRequestorsToUpdateAccess.
 - `enable_targets_to_self_add_access` / `..._remove_access` / `..._update_access` (bool, default `false` each) — enableTargetsToSelfAddAccess / enableTargetsToSelfRemoveAccess / enableTargetsToSelfUpdateAccess.
 - `on_behalf_requestors` (map, default `{}`) — the principals who can request on-behalf-of others
 (onBehalfRequestors, a subjectSet collection). Only the two subtypes Microsoft Learn documents
 as valid here are modeled: `type = "singleUser"` (set `user_id`) or `type = "groupMembers"` (set
 `group_id`) — consumed by id from the sibling `user` / `group` modules.
 EOT

 validation {
 condition = alltrue([
 for k, r in var.requestor_settings.on_behalf_requestors: contains(["singleUser", "groupMembers"], r.type)
 ])
 error_message = "Every var.requestor_settings.on_behalf_requestors[*].type must be one of: \"singleUser\", \"groupMembers\" (Microsoft Graph subjectSet collection subtypes documented as valid for accessPackageAssignmentRequestorSettings.onBehalfRequestors)."
 }

 validation {
 condition = alltrue([
 for k, r in var.requestor_settings.on_behalf_requestors:
 r.type == "singleUser" ? (try(r.user_id, null) != null && try(r.group_id, null) == null): (try(r.group_id, null) != null && try(r.user_id, null) == null)
 ])
 error_message = "Every var.requestor_settings.on_behalf_requestors[*] must set exactly the id field matching its type: user_id for \"singleUser\", group_id for \"groupMembers\" (Microsoft Graph singleUser / groupMembers resource types)."
 }
}

##############################################################################
# requestApprovalSettings — accessPackageAssignmentApprovalSettings +
# accessPackageApprovalStage (v1.0)
##############################################################################

variable "request_approval_settings" {
 type = object({
 is_approval_required_for_add = optional(bool, true)
 is_approval_required_for_update = optional(bool, true)
 is_requestor_justification_required = optional(bool, true)
 stages = optional(list(object({
 approver_information_visibility = optional(string, "default")
 duration_before_automatic_denial = optional(string)
 duration_before_escalation = optional(string)
 is_approver_justification_required = optional(bool, false)
 is_escalation_enabled = optional(bool, false)
 primary_approvers = optional(map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 manager_level = optional(number)
 })), {})
 escalation_approvers = optional(map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 manager_level = optional(number)
 })), {})
 fallback_primary_approvers = optional(map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 manager_level = optional(number)
 })), {})
 fallback_escalation_approvers = optional(map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 manager_level = optional(number)
 })), {})
 })), [])
 })
 default = {}
 description = <<-EOT
 Settings for approval of requests for an access package assignment through this policy (Microsoft
 Graph accessPackageAssignmentPolicy resource type, requestApprovalSettings property —
 accessPackageAssignmentApprovalSettings, v1.0). Required by the Update operation's full-PUT
 payload — rendered on every apply (see main.tf's PUT-full-replace gotcha).

 secure default (empty call = approval required, no self-service auto-grant): both
 `is_approval_required_for_add` and `is_approval_required_for_update` default to `true`, and
 `is_requestor_justification_required` defaults to `true`. Graph documents no explicit platform
 default for these three booleans; this is a deliberate hardening choice requiring the caller to
 explicitly opt OUT of approval (set both to `false`) rather than opt in.

 `stages` (default `[]`, at most 3 elements per Graph's own documented limit — "the one, two or three
 elements of this collection define each of the stages of approval") is modeled as an ordered
 `list(object(...))`, not a keyed map like this module's other nested collections, because stage
 POSITION carries real Graph semantics (stage 1 → stage 2 → stage 3 escalation sequence) — this is a
 deliberate deviation from this module's usual "prefer a stable-keyed map" convention, made because
 order here is load-bearing, unlike an unordered approver/target set.

 Each stage's fields (accessPackageApprovalStage, v1.0):
 - `approver_information_visibility` (string, default `"default"`) — one of "default", "notVisible",
 "visible", "unknownFutureValue" (approverInformationVisibility enum).
 - `duration_before_automatic_denial` / `duration_before_escalation` (ISO 8601 duration strings,
 e.g. "P14D", both optional, default `null`) — durationBeforeAutomaticDenial / durationBeforeEscalation.
 - `is_approver_justification_required` (bool, default `false`) — isApproverJustificationRequired.
 - `is_escalation_enabled` (bool, default `false`) — isEscalationEnabled. When `true`, populate
 `escalation_approvers` / `fallback_escalation_approvers` — not statically enforced by this
 module's type system (Graph-side apply-time concern only, see this module's README Testing
 section).
 - `primary_approvers` / `escalation_approvers` / `fallback_primary_approvers` /
 `fallback_escalation_approvers` (each a map, default `{}`) — subjectSet collections whose
 documented valid subtypes for THIS property (unlike specificAllowedTargets /
 onBehalfRequestors) include four Entitlement-Management-specific approver kinds beyond
 singleUser/groupMembers:
 - `type = "singleUser"` → set `user_id`
 - `type = "groupMembers"` → set `group_id`
 - `type = "requestorManager"` → optionally set `manager_level` (1 or 2, Graph default `1`) —
 the requesting user's manager is the approver; Microsoft Learn recommends always pairing
 this with another approver kind in the same stage in case the requestor has no manager.
 - `type = "internalSponsors"` / `"externalSponsors"` / `"targetUserSponsors"` — carry no
 id fields at all (Graph documents these subtypes with no writable properties of their own);
 same "pair with another approver kind" caution as requestorManager applies.
 EOT

 validation {
 condition = length(var.request_approval_settings.stages) <= 3
 error_message = "var.request_approval_settings.stages must contain at most 3 elements (Microsoft Graph accessPackageAssignmentApprovalSettings resource type, stages property: \"the one, two or three elements of this collection define each of the stages of approval\"). Got ${length(var.request_approval_settings.stages)}."
 }

 validation {
 condition = alltrue([
 for s in var.request_approval_settings.stages:
 contains(["default", "notVisible", "visible", "unknownFutureValue"], try(s.approver_information_visibility, "default"))
 ])
 error_message = "Every var.request_approval_settings.stages[*].approver_information_visibility must be one of: \"default\", \"notVisible\", \"visible\", \"unknownFutureValue\" (Microsoft Graph accessPackageApprovalStage resource type, approverInformationVisibility property)."
 }

 validation {
 condition = (var.request_approval_settings.is_approval_required_for_add || var.request_approval_settings.is_approval_required_for_update) ? length(var.request_approval_settings.stages) > 0: true
 error_message = "var.request_approval_settings.stages must contain at least one stage when is_approval_required_for_add or is_approval_required_for_update is true (an approval-required policy with zero approval stages has no one who can approve — Graph is expected to reject this combination at apply time; this module catches it at plan time instead)."
 }

 validation {
 condition = alltrue(flatten([
 for s in var.request_approval_settings.stages: [
 for k, a in merge(try(s.primary_approvers, {}),
 try(s.escalation_approvers, {}),
 try(s.fallback_primary_approvers, {}),
 try(s.fallback_escalation_approvers, {}),): contains(["singleUser", "groupMembers", "requestorManager", "internalSponsors", "externalSponsors", "targetUserSponsors"], a.type)
 ]
 ]))
 error_message = "Every approver entry's type across var.request_approval_settings.stages[*].{primary_approvers,escalation_approvers,fallback_primary_approvers,fallback_escalation_approvers} must be one of: \"singleUser\", \"groupMembers\", \"requestorManager\", \"internalSponsors\", \"externalSponsors\", \"targetUserSponsors\" (Microsoft Graph subjectSet collection subtypes documented as valid for accessPackageApprovalStage approver properties)."
 }

 validation {
 condition = alltrue(flatten([
 for s in var.request_approval_settings.stages: [
 for k, a in merge(try(s.primary_approvers, {}),
 try(s.escalation_approvers, {}),
 try(s.fallback_primary_approvers, {}),
 try(s.fallback_escalation_approvers, {}),):
 a.type == "singleUser" ? try(a.user_id, null) != null: (a.type == "groupMembers" ? try(a.group_id, null) != null: true)
 ]
 ]))
 error_message = "Every approver entry with type = \"singleUser\" must set user_id, and every entry with type = \"groupMembers\" must set group_id, across var.request_approval_settings.stages[*]'s approver maps (Microsoft Graph singleUser / groupMembers resource types)."
 }
}

##############################################################################
# reviewSettings — accessPackageAssignmentReviewSettings (v1.0)
##############################################################################

variable "review_settings" {
 type = object({
 is_enabled = optional(bool, false)
 is_recommendation_enabled = optional(bool, true)
 is_reviewer_justification_required = optional(bool, true)
 is_self_review = optional(bool, false)
 expiration_behavior = optional(string, "keepAccess")
 primary_reviewers = optional(map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 })), {})
 fallback_reviewers = optional(map(object({
 type = string
 user_id = optional(string)
 group_id = optional(string)
 })), {})
 schedule = optional(object({
 start_date_time = optional(string)
 recurrence = optional(object({
 pattern_type = optional(string, "absoluteMonthly")
 interval = optional(number, 1)
 days_of_week = optional(list(string), [])
 day_of_month = optional(number)
 month = optional(number)
 range_type = optional(string, "noEnd")
 end_date = optional(string)
 number_of_occurrences = optional(number)
 }))
 }))
 })
 default = {}
 description = <<-EOT
 Settings for access reviews of assignments through this policy (Microsoft Graph
 accessPackageAssignmentPolicy resource type, reviewSettings property —
 accessPackageAssignmentReviewSettings, v1.0 — NOT the deprecated/beta assignmentReviewSettings type
 with reviewerType/recurrenceType/durationInDays; this module targets only the current v1.0 shape).
 Required by the Update operation's full-PUT payload — rendered on every apply (see main.tf's
 PUT-full-replace gotcha).

 secure default: `is_enabled` defaults to `false` (no periodic access reviews required) — Graph
 documents no platform default for this property; a caller opts in explicitly. When you do set
 `is_enabled = true`, `is_recommendation_enabled` and `is_reviewer_justification_required` default to
 `true` (Graph's own documented default for both, per the resource type page), and
 `expiration_behavior` defaults to `"keepAccess"` (Graph enum member; this module does not silently
 default to `"removeAccess"`, since an invented default stricter than Graph's own would itself be
 an undocumented behavior change — the caller must opt into `"removeAccess"` explicitly if that is the
 desired governance posture).

 - `expiration_behavior` — one of "keepAccess", "removeAccess", "acceptAccessRecommendation",
 "unknownFutureValue" (accessReviewExpirationBehavior enum).
 - `primary_reviewers` / `fallback_reviewers` (map, default `{}`) — subjectSet collections. Only
 `type = "singleUser"` (set `user_id`) / `type = "groupMembers"` (set `group_id`) are modeled —
 Microsoft Learn documents reviewSettings.reviewers as consuming these two subtypes (via the
 singleUser / groupMembers resource type pages' own "used in" lists), not the four
 approval-stage-only sponsor/manager subtypes. Meaningful only when `is_enabled = true` and
 `is_self_review = false`.
 - `schedule` (optional object) — entitlementManagementSchedule: `start_date_time` (ISO 8601 / RFC
 3339) plus a deliberately-flattened `recurrence` sub-object (see this file's header comment for
 the patternedRecurrence fields excluded from this v1 schema — firstDayOfWeek, index,
 recurrenceTimeZone):
 - `pattern_type` (default `"absoluteMonthly"`) — one of "daily", "weekly", "absoluteMonthly",
 "relativeMonthly", "absoluteYearly", "relativeYearly" (recurrencePattern.type).
 - `interval` (default `1`) — recurrencePattern.interval.
 - `days_of_week` (default `[]`) — only meaningful for "weekly"/"relativeMonthly"/
 "relativeYearly" patterns.
 - `day_of_month` — only meaningful for "absoluteMonthly"/"absoluteYearly".
 - `month` — only meaningful for "absoluteYearly"/"relativeYearly".
 - `range_type` (default `"noEnd"`) — one of "endDate", "noEnd", "numbered"
 (recurrenceRange.type). Access reviews recurring indefinitely (the common case) use the
 default.
 - `end_date` — required (by Graph) when `range_type = "endDate"`.
 - `number_of_occurrences` — required (by Graph) when `range_type = "numbered"`.
 EOT

 validation {
 condition = contains(["keepAccess", "removeAccess", "acceptAccessRecommendation", "unknownFutureValue"], var.review_settings.expiration_behavior)
 error_message = "var.review_settings.expiration_behavior must be one of: \"keepAccess\", \"removeAccess\", \"acceptAccessRecommendation\", \"unknownFutureValue\" (Microsoft Graph accessPackageAssignmentReviewSettings resource type, expirationBehavior property — accessReviewExpirationBehavior enum). Got: \"${var.review_settings.expiration_behavior}\"."
 }

 validation {
 condition = alltrue(concat([for k, r in var.review_settings.primary_reviewers: contains(["singleUser", "groupMembers"], r.type)],
 [for k, r in var.review_settings.fallback_reviewers: contains(["singleUser", "groupMembers"], r.type)],))
 error_message = "Every var.review_settings.primary_reviewers[*].type / fallback_reviewers[*].type must be one of: \"singleUser\", \"groupMembers\" (Microsoft Graph subjectSet collection subtypes documented as valid for accessPackageAssignmentReviewSettings reviewer properties)."
 }

 validation {
 condition = alltrue(concat([for k, r in var.review_settings.primary_reviewers: r.type == "singleUser" ? try(r.user_id, null) != null: try(r.group_id, null) != null],
 [for k, r in var.review_settings.fallback_reviewers: r.type == "singleUser" ? try(r.user_id, null) != null: try(r.group_id, null) != null],))
 error_message = "Every reviewer entry must set the id field matching its type: user_id for \"singleUser\", group_id for \"groupMembers\" (Microsoft Graph singleUser / groupMembers resource types), across var.review_settings.primary_reviewers / fallback_reviewers."
 }

 validation {
 condition = try(var.review_settings.schedule.recurrence.pattern_type, null) == null ? true: contains(["daily", "weekly", "absoluteMonthly", "relativeMonthly", "absoluteYearly", "relativeYearly"], var.review_settings.schedule.recurrence.pattern_type)
 error_message = "var.review_settings.schedule.recurrence.pattern_type must be one of: \"daily\", \"weekly\", \"absoluteMonthly\", \"relativeMonthly\", \"absoluteYearly\", \"relativeYearly\" (Microsoft Graph recurrencePattern resource type, type property)."
 }

 validation {
 condition = try(var.review_settings.schedule.recurrence.range_type, null) == null ? true: contains(["endDate", "noEnd", "numbered"], var.review_settings.schedule.recurrence.range_type)
 error_message = "var.review_settings.schedule.recurrence.range_type must be one of: \"endDate\", \"noEnd\", \"numbered\" (Microsoft Graph recurrenceRange resource type, type property)."
 }
}
