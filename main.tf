##############################################################################
# terraform-msgraph-access-package-assignment-policy — main.tf
#
# Keystone resource: msgraph_resource.this at url =
# "identityGovernance/entitlementManagement/assignmentPolicies" (Graph v1.0). owns full
# create/read/update/delete lifecycle of this entity — see this module's embedded design record's "Provider
# resource selection" (standalone module, no separate SCOPE.md file exists).
#
# ============================================================================================
# CRITICAL — THIS ENTITY'S UPDATE OPERATION IS A PUT (FULL-OBJECT REPLACE), NOT A PATCH.
# ============================================================================================
# Confirmed directly against the Update operation page's documented HTTP request:
# PUT /identityGovernance/entitlementManagement/assignmentPolicies/{accessPackageAssignmentPolicyId}
# (https://learn.microsoft.com/graph/api/accesspackageassignmentpolicy-update?view=graph-rest-1.0)
# — materially different from every other governance-domain module in this authoring batch
# (administrative-unit, access-package, access-package-catalog all use PATCH). `update_method = "PUT"`
# below is REQUIRED, not decorative — the msgraph provider's `msgraph_resource` defaults `update_method`
# to `"PATCH"`; leaving the default here would silently send partial PATCH semantics against an
# endpoint that actually requires a full replace, which is the OPPOSITE of what this module needs.
#
# Because Update is a full PUT, `body` below renders the COMPLETE object on every single apply —
# every variable, including every optional nested object, resolves to either its real value or an
# explicit null/empty default (never a conditionally-omitted map key). A field that is missing from
# the PUT payload is not "left alone" by Graph the way an omitted PATCH field would be — omitting a key
# a caller previously set (stages, onBehalfRequestors, reviewSettings, automaticRequestSettings, etc.)
# silently clears it back to empty/default on the very next apply. See variables.tf's header comment
# for the full list of properties this module deliberately does NOT render at all
# (accessPackageNotificationSettings, questions) and the accompanying caution against configuring those
# two out-of-band on a policy this module manages.
##############################################################################

locals {
 # --------------------------------------------------------------------------------------------
 # Polymorphic subjectSet renderers — two subtypes (singleUser / groupMembers) are legal for
 # specificAllowedTargets, requestorSettings.onBehalfRequestors, and reviewSettings' reviewer
 # properties. Each local below is the same one-line ternary pattern, repeated per call site rather
 # than factored into a shared "function" — Terraform has no user-defined function construct to
 # factor it into.
 # --------------------------------------------------------------------------------------------
 specific_allowed_targets_rendered = [
 for k, t in var.specific_allowed_targets: (t.type == "singleUser"
 ? { "@odata.type" = "#microsoft.graph.singleUser", userId = t.user_id }
: { "@odata.type" = "#microsoft.graph.groupMembers", groupId = t.group_id })
 ]

 on_behalf_requestors_rendered = [
 for k, r in var.requestor_settings.on_behalf_requestors: (r.type == "singleUser"
 ? { "@odata.type" = "#microsoft.graph.singleUser", userId = r.user_id }
: { "@odata.type" = "#microsoft.graph.groupMembers", groupId = r.group_id })
 ]

 primary_reviewers_rendered = [
 for k, r in var.review_settings.primary_reviewers: (r.type == "singleUser"
 ? { "@odata.type" = "#microsoft.graph.singleUser", userId = r.user_id }
: { "@odata.type" = "#microsoft.graph.groupMembers", groupId = r.group_id })
 ]

 fallback_reviewers_rendered = [
 for k, r in var.review_settings.fallback_reviewers: (r.type == "singleUser"
 ? { "@odata.type" = "#microsoft.graph.singleUser", userId = r.user_id }
: { "@odata.type" = "#microsoft.graph.groupMembers", groupId = r.group_id })
 ]

 # --------------------------------------------------------------------------------------------
 # Approval-stage approver renderer — six legal subtypes (singleUser, groupMembers,
 # requestorManager, internalSponsors, externalSponsors, targetUserSponsors), legal ONLY inside an
 # accessPackageApprovalStage's four approver properties, per Microsoft Learn's "used in" lists on
 # each subtype's resource-type page. internalSponsors/externalSponsors/targetUserSponsors carry no
 # writable properties of their own (Graph documents them with "Properties: None").
 # --------------------------------------------------------------------------------------------
 stages_rendered = [
 for stage in var.request_approval_settings.stages: {
 approverInformationVisibility = stage.approver_information_visibility
 durationBeforeAutomaticDenial = try(stage.duration_before_automatic_denial, null)
 durationBeforeEscalation = try(stage.duration_before_escalation, null)
 isApproverJustificationRequired = stage.is_approver_justification_required
 isEscalationEnabled = stage.is_escalation_enabled

 primaryApprovers = [
 for k, a in stage.primary_approvers: (a.type == "singleUser" ? { "@odata.type" = "#microsoft.graph.singleUser", userId = a.user_id }:
 a.type == "groupMembers" ? { "@odata.type" = "#microsoft.graph.groupMembers", groupId = a.group_id }:
 a.type == "requestorManager" ? { "@odata.type" = "#microsoft.graph.requestorManager", managerLevel = try(a.manager_level, null) }:
 a.type == "internalSponsors" ? { "@odata.type" = "#microsoft.graph.internalSponsors" }:
 a.type == "externalSponsors" ? { "@odata.type" = "#microsoft.graph.externalSponsors" }:
 { "@odata.type" = "#microsoft.graph.targetUserSponsors" })
 ]

 escalationApprovers = [
 for k, a in stage.escalation_approvers: (a.type == "singleUser" ? { "@odata.type" = "#microsoft.graph.singleUser", userId = a.user_id }:
 a.type == "groupMembers" ? { "@odata.type" = "#microsoft.graph.groupMembers", groupId = a.group_id }:
 a.type == "requestorManager" ? { "@odata.type" = "#microsoft.graph.requestorManager", managerLevel = try(a.manager_level, null) }:
 a.type == "internalSponsors" ? { "@odata.type" = "#microsoft.graph.internalSponsors" }:
 a.type == "externalSponsors" ? { "@odata.type" = "#microsoft.graph.externalSponsors" }:
 { "@odata.type" = "#microsoft.graph.targetUserSponsors" })
 ]

 fallbackPrimaryApprovers = [
 for k, a in stage.fallback_primary_approvers: (a.type == "singleUser" ? { "@odata.type" = "#microsoft.graph.singleUser", userId = a.user_id }:
 a.type == "groupMembers" ? { "@odata.type" = "#microsoft.graph.groupMembers", groupId = a.group_id }:
 a.type == "requestorManager" ? { "@odata.type" = "#microsoft.graph.requestorManager", managerLevel = try(a.manager_level, null) }:
 a.type == "internalSponsors" ? { "@odata.type" = "#microsoft.graph.internalSponsors" }:
 a.type == "externalSponsors" ? { "@odata.type" = "#microsoft.graph.externalSponsors" }:
 { "@odata.type" = "#microsoft.graph.targetUserSponsors" })
 ]

 fallbackEscalationApprovers = [
 for k, a in stage.fallback_escalation_approvers: (a.type == "singleUser" ? { "@odata.type" = "#microsoft.graph.singleUser", userId = a.user_id }:
 a.type == "groupMembers" ? { "@odata.type" = "#microsoft.graph.groupMembers", groupId = a.group_id }:
 a.type == "requestorManager" ? { "@odata.type" = "#microsoft.graph.requestorManager", managerLevel = try(a.manager_level, null) }:
 a.type == "internalSponsors" ? { "@odata.type" = "#microsoft.graph.internalSponsors" }:
 a.type == "externalSponsors" ? { "@odata.type" = "#microsoft.graph.externalSponsors" }:
 { "@odata.type" = "#microsoft.graph.targetUserSponsors" })
 ]
 }
 ]

 # --------------------------------------------------------------------------------------------
 # reviewSettings.schedule — entitlementManagementSchedule { startDateTime, recurrence }, where
 # recurrence (patternedRecurrence) is itself { pattern: recurrencePattern, range: recurrenceRange }.
 # variables.tf deliberately flattens pattern+range into one review_settings.schedule.recurrence
 # object for caller ergonomics; reconstructed into Graph's real nested pattern/range shape here.
 # recurrenceRange.startDate is documented Required — this module reuses the schedule's own
 # start_date_time for it rather than exposing a second, redundant start-date variable (see
 # variables.tf's review_settings description and this module's README Design Decisions).
 # --------------------------------------------------------------------------------------------
 review_recurrence_rendered = try(var.review_settings.schedule.recurrence, null) == null ? null: {
 pattern = {
 type = var.review_settings.schedule.recurrence.pattern_type
 interval = var.review_settings.schedule.recurrence.interval
 daysOfWeek = var.review_settings.schedule.recurrence.days_of_week
 dayOfMonth = try(var.review_settings.schedule.recurrence.day_of_month, null)
 month = try(var.review_settings.schedule.recurrence.month, null)
 }
 range = {
 type = var.review_settings.schedule.recurrence.range_type
 startDate = try(var.review_settings.schedule.start_date_time, null)
 endDate = try(var.review_settings.schedule.recurrence.end_date, null)
 numberOfOccurrences = try(var.review_settings.schedule.recurrence.number_of_occurrences, null)
 }
 }

 review_schedule_rendered = var.review_settings.schedule == null ? null: {
 startDateTime = try(var.review_settings.schedule.start_date_time, null)
 recurrence = local.review_recurrence_rendered
 }
}

resource "msgraph_resource" "this" {
 url = "identityGovernance/entitlementManagement/assignmentPolicies"

 # REQUIRED — see this file's header comment. Do not remove or rely on the provider's PATCH default.
 update_method = "PUT"

 body = {
 displayName = var.display_name
 description = try(var.description, null)

 # accessPackage — documented-immutable (Provider gotchas / variables.tf), rendered on every PUT
 # regardless, since accessPackage.id is part of the object's complete shape.
 accessPackage = {
 id = var.access_package_id
 }

 allowedTargetScope = var.allowed_target_scope

 # Presence, not a boolean flag, is what makes this an AUTOMATIC assignment policy — see
 # variables.tf's automatic_request_settings description. Rendered null (property present with a
 # null value) for the far more common request-based policy, never conditionally omitted.
 automaticRequestSettings = var.automatic_request_settings == null ? null: {
 requestAccessForAllowedTargets = var.automatic_request_settings.request_access_for_allowed_targets
 removeAccessWhenTargetLeavesAllowedTargets = var.automatic_request_settings.remove_access_when_target_leaves_allowed_targets
 gracePeriodBeforeAccessRemoval = try(var.automatic_request_settings.grace_period_before_access_removal, null)
 }

 specificAllowedTargets = local.specific_allowed_targets_rendered

 expiration = {
 type = var.expiration.type
 endDateTime = try(var.expiration.end_date_time, null)
 duration = try(var.expiration.duration, null)
 }

 requestorSettings = {
 allowCustomAssignmentSchedule = var.requestor_settings.allow_custom_assignment_schedule
 enableOnBehalfRequestorsToAddAccess = var.requestor_settings.enable_on_behalf_requestors_to_add_access
 enableOnBehalfRequestorsToRemoveAccess = var.requestor_settings.enable_on_behalf_requestors_to_remove_access
 enableOnBehalfRequestorsToUpdateAccess = var.requestor_settings.enable_on_behalf_requestors_to_update_access
 enableTargetsToSelfAddAccess = var.requestor_settings.enable_targets_to_self_add_access
 enableTargetsToSelfRemoveAccess = var.requestor_settings.enable_targets_to_self_remove_access
 enableTargetsToSelfUpdateAccess = var.requestor_settings.enable_targets_to_self_update_access
 onBehalfRequestors = local.on_behalf_requestors_rendered
 }

 requestApprovalSettings = {
 isApprovalRequiredForAdd = var.request_approval_settings.is_approval_required_for_add
 isApprovalRequiredForUpdate = var.request_approval_settings.is_approval_required_for_update
 isRequestorJustificationRequired = var.request_approval_settings.is_requestor_justification_required
 stages = local.stages_rendered
 }

 reviewSettings = {
 isEnabled = var.review_settings.is_enabled
 isRecommendationEnabled = var.review_settings.is_recommendation_enabled
 isReviewerJustificationRequired = var.review_settings.is_reviewer_justification_required
 isSelfReview = var.review_settings.is_self_review
 expirationBehavior = var.review_settings.expiration_behavior
 primaryReviewers = local.primary_reviewers_rendered
 fallbackReviewers = local.fallback_reviewers_rendered
 schedule = local.review_schedule_rendered
 }
 }
}
