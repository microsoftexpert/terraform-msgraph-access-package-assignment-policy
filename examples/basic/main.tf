##############################################################################
# terraform-msgraph-access-package-assignment-policy — examples/basic/main.tf
#
# Smallest real call: the two Graph-required properties (access_package_id, display_name) plus
# expiration, which this module deliberately leaves with NO Terraform-level default (see
# variables.tf) — the caller must choose an expiration posture explicitly. Every other object
# (requestor_settings, request_approval_settings, review_settings, specific_allowed_targets,
# automatic_request_settings) is left at its secure default. The caller configures the `msgraph`
# provider's authentication in this root module — never inside the child module.
##############################################################################

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 msgraph = {
 source = "microsoft/msgraph"
 version = "0.3.0"
 }
 }
}

provider "msgraph" {}

module "assignment_policy" {
 source = "../.."

 access_package_id = "49d2c59b-0a81-463d-a8ec-ddad3935d8a0"
 display_name = "Marketing Campaign Access — Direct Assignment"
 description = "Administrators assign this access package directly; no self-service requests."

 # No expiration default is provided by this module — an explicit choice is required. "noExpiration"
 # is used here for illustration only; a real policy should choose deliberately (see README Example 4
 # for an afterDuration-based expiring policy).
 expiration = {
 type = "noExpiration"
 }

 # Secure defaults left in place: allowed_target_scope = "notSpecified" (no one is in scope until
 # widened), requestor_settings' enable_*/allow_* booleans all false (no self-service, no on-behalf-of
 # requesting), request_approval_settings' is_approval_required_for_add/update = true with zero stages
 # — see README Troubleshooting: this combination is REJECTED by Graph at apply time (approval
 # required but no one configured to approve). A real policy must either set both
 # is_approval_required_for_add/update = false, or supply at least one approval stage — this example
 # takes the direct-assignment route (no self-service, approval not required) below.
 request_approval_settings = {
 is_approval_required_for_add = false
 is_approval_required_for_update = false
 }
}

output "assignment_policy_id" {
 value = module.assignment_policy.id
}
